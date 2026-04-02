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
