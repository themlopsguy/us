#!/bin/bash

KEY_ID="D8VWX24MAH"
TEAM_ID="AQ5592YQQP"
BUNDLE_ID="com.gallenlabs.us"
DEVICE_TOKEN="ab619a5ae3d00d659f7f857f0243bbd4e37653de316223c1cab5edad7e240108"
KEY_FILE="$HOME/Downloads/AuthKey_D8VWX24MAH.p8"  # <-- UPDATE THIS PATH if different

# Generate JWT
JWT_HEADER=$(printf '{"alg":"ES256","kid":"%s"}' "$KEY_ID" | openssl base64 -e -A | tr '+/' '-_' | tr -d '=')
JWT_CLAIMS=$(printf '{"iss":"%s","iat":%d}' "$TEAM_ID" "$(date +%s)" | openssl base64 -e -A | tr '+/' '-_' | tr -d '=')
JWT_SIGNATURE=$(printf '%s.%s' "$JWT_HEADER" "$JWT_CLAIMS" | openssl dgst -sha256 -sign "$KEY_FILE" | openssl base64 -e -A | tr '+/' '-_' | tr -d '=')
JWT="$JWT_HEADER.$JWT_CLAIMS.$JWT_SIGNATURE"

# Send to APNs SANDBOX
curl -v \
  --http2 \
  -H "authorization: bearer $JWT" \
  -H "apns-topic: $BUNDLE_ID" \
  -H "apns-push-type: alert" \
  -d '{"aps":{"alert":{"title":"Direct APNs Test","body":"This bypasses Firebase"}}}' \
  "https://api.sandbox.push.apple.com/3/device/$DEVICE_TOKEN"
