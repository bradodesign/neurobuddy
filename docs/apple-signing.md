# Signing Norte with Apple

With an Apple Developer account, Norte opens on a Mac without the warning. You do this once. After that, GitHub signs each release by itself.

Nobody should send these files or passwords in a chat, an email or an issue. They go straight into GitHub's secrets, where nobody can read them back.

## 1. The account

Join the [Apple Developer Program](https://developer.apple.com/programs/enroll/) as an individual. Use your legal name and your own card. Do it early: Apple may ask for your ID, and some people wait days or weeks.

## 2. The certificate

1. On your Mac, open **Keychain Access**. In the menu, choose **Certificate Assistant**, then **Request a Certificate From a Certificate Authority**. Write your email, choose **Saved to disk** and save the file.
2. Open [Certificates](https://developer.apple.com/account/resources/certificates/list), press **+** and choose **Developer ID Application**. Send the file from step 1, then download the certificate and open it.
3. Back in Keychain Access, under **My Certificates**, right-click **Developer ID Application** and choose **Export**. Save it as `norte.p12`, with a new password.

Keep a copy of `norte.p12` somewhere safe.

## 3. The key for Apple's check

In [App Store Connect](https://appstoreconnect.apple.com/access/integrations/api), under **Users and Access**, **Integrations**, make a **Team key** with the **Developer** role. Download the `.p8` file. Apple only lets you download it once. Note the **Key ID** and the **Issuer ID**.

## 4. The five secrets

On GitHub, open [Settings, Secrets and variables, Actions](https://github.com/bradodesign/neurobuddy/settings/secrets/actions) and add these:

| Name | What goes in |
|---|---|
| `APPLE_CERTIFICATE` | The certificate as text. In Terminal, in the folder with the file: `base64 -i norte.p12 \| pbcopy`. Then paste. |
| `APPLE_CERTIFICATE_PASSWORD` | The password you gave `norte.p12` |
| `APPLE_API_KEY` | Everything inside the `.p8` file |
| `APPLE_API_KEY_ID` | The Key ID |
| `APPLE_API_ISSUER` | The Issuer ID |

## 5. Each release

1. **Actions**, **Build Norte**, **Run workflow**, on `main`. GitHub builds Norte, signs it and waits for Apple's answer.
2. **Actions**, **Release Norte**, **Run workflow**. It makes a draft, and refuses if Apple hasn't checked the Mac app.
3. Open the draft, download the `.dmg` and try it on a Mac. Then press **Publish**.

Pull requests never use these secrets. Their builds are for testing and still show the warning.
