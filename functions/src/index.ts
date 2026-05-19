import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";

initializeApp();

/**
 * Triggers when a game session's status transitions to "waiting".
 * Sends a push notification to the partner via FCM.
 */
export const onGameSessionWaiting = onDocumentWritten(
  "couples/{coupleId}/gameSessions/{gameId}",
  async (event) => {
    const afterData = event.data?.after?.data();
    const beforeData = event.data?.before?.data();

    if (!afterData) return;

    const status = afterData.status as string;
    const previousStatus = beforeData?.status as string | undefined;

    // Only fire when status transitions TO "waiting"
    if (status !== "waiting" || previousStatus === "waiting") return;

    const initiatedBy = afterData.initiatedBy as string | undefined;
    const coupleId = event.params.coupleId;
    const gameId = event.params.gameId;

    if (!initiatedBy) return;

    const db = getFirestore();

    // Find the partner
    const coupleSnap = await db.doc(`couples/${coupleId}`).get();
    const members: string[] = coupleSnap.data()?.members ?? [];
    const partnerUid = members.find((uid) => uid !== initiatedBy);
    if (!partnerUid) return;

    // Get partner's FCM token
    const partnerSnap = await db.doc(`users/${partnerUid}`).get();
    const fcmToken = partnerSnap.data()?.fcmToken as string | undefined;
    if (!fcmToken) return;

    const gameTitles: Record<string, string> = {
      drawing_challenge: "Drawing Challenge",
      this_or_that: "This or That",
      quiz: "Quiz",
    };
    const gameTitle = gameTitles[gameId] ?? "a game";

    try {
      await getMessaging().send({
        token: fcmToken,
        notification: {
          title: "Your partner wants to play!",
          body: `They started a ${gameTitle} and are waiting for you.`,
        },
        data: {
          type: "game_invite",
          gameId: gameId,
          coupleId: coupleId,
        },
        apns: {
          headers: {
            "apns-push-type": "alert",
          },
          payload: {
            aps: {
              sound: "default",
            },
          },
        },
      });

      console.log(`Notification sent to ${partnerUid} for game ${gameId}.`);
    } catch (err) {
      console.error(`Failed to send to ${partnerUid}:`, err);
    }
  }
);

/**
 * Triggers when a quiz answers doc is written. If a partner just transitioned
 * a submission to "completed", notify the other partner — different copy and
 * deep-link target depending on whether the other partner is also done.
 *
 * Doc shape (denormalized fields, populated by iOS):
 *   {
 *     quizId: string,
 *     quizTitle?: string,
 *     topicId?: string,
 *     submissions: { [uid]: { answers, startedAt, completedAt?: Timestamp } }
 *   }
 */
export const onQuizCompleted = onDocumentWritten(
  "couples/{coupleId}/quizAnswers/{quizId}",
  async (event) => {
    const afterData = event.data?.after?.data();
    if (!afterData) return; // doc deleted
    const beforeData = event.data?.before?.data() ?? {};

    const afterSubs = (afterData.submissions ?? {}) as Record<string, any>;
    const beforeSubs = (beforeData.submissions ?? {}) as Record<string, any>;

    // Identify any uid whose `completedAt` newly went from missing → set in
    // this write. Normally exactly one user per write, but loop defensively.
    const newlyCompletedUIDs: string[] = [];
    for (const [uid, sub] of Object.entries(afterSubs)) {
      const wasCompleted = beforeSubs?.[uid]?.completedAt != null;
      const isCompleted = sub?.completedAt != null;
      if (!wasCompleted && isCompleted) {
        newlyCompletedUIDs.push(uid);
      }
    }
    if (newlyCompletedUIDs.length === 0) return;

    const coupleId = event.params.coupleId as string;
    const quizId = event.params.quizId as string;
    const quizTitle = (afterData.quizTitle as string | undefined) ?? "a quiz";
    const topicId = (afterData.topicId as string | undefined) ?? "";

    const db = getFirestore();
    const coupleSnap = await db.doc(`couples/${coupleId}`).get();
    const members = (coupleSnap.data()?.members ?? []) as string[];

    for (const completerUid of newlyCompletedUIDs) {
      const partnerUid = members.find((u) => u !== completerUid);
      if (!partnerUid) continue;

      const [partnerSnap, completerSnap] = await Promise.all([
        db.doc(`users/${partnerUid}`).get(),
        db.doc(`users/${completerUid}`).get(),
      ]);
      const fcmToken = partnerSnap.data()?.fcmToken as string | undefined;
      if (!fcmToken) continue;

      const completerName =
        (completerSnap.data()?.displayName as string | undefined)?.trim() ||
        "Your partner";

      // Both done now? Determines copy + deep-link target.
      const partnerIsCompleted =
        afterSubs[partnerUid]?.completedAt != null;

      const title = partnerIsCompleted
        ? `${completerName} finished ${quizTitle}`
        : `${completerName} finished ${quizTitle}`;
      const body = partnerIsCompleted
        ? "See how you compare!"
        : "Your turn — take it whenever you're ready.";
      const destination = partnerIsCompleted ? "quiz_results" : "quiz_topic";

      try {
        await getMessaging().send({
          token: fcmToken,
          notification: { title, body },
          data: {
            type: "quiz_completed",
            destination,
            quizId,
            topicId,
            coupleId,
          },
          apns: {
            headers: { "apns-push-type": "alert" },
            payload: { aps: { sound: "default" } },
          },
        });
        console.log(
          `[onQuizCompleted] sent to ${partnerUid} (destination=${destination}, quiz=${quizId})`
        );
      } catch (err) {
        console.error(`[onQuizCompleted] send failed for ${partnerUid}:`, err);
      }
    }
  }
);
