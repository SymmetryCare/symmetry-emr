# Intro call transcript in EMR (backend spec)

**Written 2026-12-24**, for task 7.2 of the EMR task list. In EMR, Patient Profile →
Initial Contact has an **Intro Call Details** button. It should show the transcript of
the intro call made from RIS during intake.

## Read this first: there is no transcript to return yet

The task says "return the RIS intro call transcript to EMR", but RIS does not have one:

| What we checked | What we found |
|---|---|
| RIS → Contact panel → **Call** button | A design only. It switches the panel to "Live Call" and does not place a call |
| RIS → Contact panel → **Transcripts** tab | Four sample messages written in the code (`calls_screen.dart`, `CallTranscriptTab`) |
| Backend `Call`, `CallParticipant`, `CallHistory` tables | Who called, when and for how long. No recording, no text, no patient ID |
| Backend `InitialContact` table | Only the tick `introCallComplete`. No link to a call |

The backend was checked in our copy from 25 July 2026. If any of this was built since,
tell us and skip that part.

So there are two parts. **Part 1 is small and can go live now.** Part 2 creates the
transcripts and needs decisions first.

## Where it stands (2026-12-25)

| Piece | State |
|---|---|
| Part 1 endpoint | **Done**, backend `ae22c3c7`. Staff of the patient's company only |
| 2.2 `Call.patientId`, `Call.purpose`; 2.3 `CallTranscript` table | **Done** (migration `20261225120000_intro_call_transcript`). The endpoint reads this table |
| 2.1 Placing the phone call, recording, speech-to-text | **Not started.** Waits for the speech-to-text BAA (answer 3) |
| 2.4 RIS Transcripts tab | Not started. Needs 2.1 |

Until 2.1 is built, no `CallTranscript` rows exist, so every patient gets `NOT_RECORDED`.

## What the EMR does now (done)

- The button shows only when `introCallComplete` is true. This has not changed.
- Clicking it calls the endpoint in Part 1 and shows the conversation: staff on the left,
  patient on the right, with names and times. It is read-only.
- It also handles: loading, still processing (with Refresh), no transcript, could not be
  transcribed, and a failed request (with Try again).
- Until the endpoint is live the server answers 404, and the popup says "There is no
  intro call transcript for this patient."

Code: `intro_call_details_popup.dart`, `intro_call_transcript_data.dart`,
`intro_call_transcript_manager.dart`.

## Part 1. The endpoint EMR reads

`GET /initial-contact/patient/:pt_id/intro-call-transcript`

`pt_id` is the same ID that `GET /initial-contact/patient/:pt_id` takes.

```json
{
  "status": "READY",
  "callId": 123,
  "startedAt": "2026-12-18T22:05:00.000Z",
  "durationSeconds": 740,
  "staffName": "Test Staff",
  "messages": [
    {
      "speaker": "STAFF",
      "speakerName": "Test Staff",
      "text": "Is now a good time to talk?",
      "spokenAt": "2026-12-18T22:05:04.000Z"
    },
    {
      "speaker": "CONTACT",
      "speakerName": "Test Patient",
      "text": "Yes, I am home.",
      "spokenAt": "2026-12-18T22:05:09.000Z"
    }
  ]
}
```

| Field | Type | Notes |
|---|---|---|
| `status` | string, required | See the next table |
| `callId` | number or null | Not shown in EMR. Useful for support |
| `startedAt` | ISO date or null | Real UTC time, see below |
| `durationSeconds` | number or null | |
| `staffName` | string or null | The person who made the call |
| `messages` | array, required | Oldest first. `[]` unless the status is `READY` |
| `messages[].speaker` | `STAFF` or `CONTACT` | `CONTACT` is the patient or their representative |
| `messages[].speakerName` | string or null | If empty, EMR shows "Staff" or "Patient". Send the name when a representative was speaking |
| `messages[].text` | string, required | Plain text, no HTML |
| `messages[].spokenAt` | ISO date or null | Real UTC time |

| `status` | When | EMR shows |
|---|---|---|
| `READY` | The transcript is saved | The conversation |
| `PROCESSING` | The call ended and is being turned into text | "Transcript in progress" and Refresh |
| `NOT_RECORDED` | No recorded intro call for this patient | "There is no intro call transcript for this patient." |
| `FAILED` | The call could not be turned into text | "The intro call could not be turned into text." |

Rules:

- **No transcript is not an error.** Return `200` with `NOT_RECORDED` and `messages: []`.
  This is common: staff can tick "Intro Call Complete" after calling from their own phone.
- **Times are real UTC.** Visit times are stored as clinic time with a `Z`. Call times are
  not: `Call.startTime` uses `now()`. EMR converts these to the user's local time.
- **More than one intro call:** return the latest `READY` one. If none is ready, return
  the latest call's status.
- **Access:** JWT as usual, and only for users who may open this patient's chart. Return
  `403` otherwise. Check the patient's company too. Today
  `GET /initial-contact/patient/:pt_id` checks only the login, so do not copy that.
- **Privacy:** the text is patient health information. Do not write it to the API logs.

**Until Part 2 is done**, this endpoint can return `NOT_RECORDED` for everyone. EMR needs
no further change when real transcripts arrive.

## Part 2. Creating the transcript

### 2.1 Place a real call from RIS

The RIS Contact panel needs a real call behind its Call button. The current call API
(`POST /calls/initiate`) calls **app users** through Agora. The Contact panel is a **phone
dial pad**, and a new referral usually has no app account, so this most likely needs a
phone calling service. See question 1.

### 2.2 Link the call to the patient (fields added)

When the call starts, the RIS frontend will send the patient and the purpose. These fields
now exist:

```
Call.patientId  Int?      // pt_id of the referral
Call.purpose    String?   // "INTRO_CALL"
```

### 2.3 Record, turn into text, save

1. When an `INTRO_CALL` starts, record it with staff and patient on **separate audio
   tracks**, so each line has the right speaker.
2. When it ends, set the transcript to `PROCESSING` and start the speech-to-text job.
3. Save the messages and set `READY`. If it fails after retries, set `FAILED`.
4. If nobody answered, do not create a transcript.
5. Once the text is saved, delete the audio (answer 4).
6. At the start of the call, play "This call is being recorded" (answer 2).

Table (added; it has no foreign key to `Call`, so deleting a call never deletes the
transcript, which is part of the medical record):

```
model CallTranscript {
  transcriptId  Int      @id @default(autoincrement())
  callId        Int      @unique
  patientId     Int
  status        String   // PROCESSING | READY | FAILED
  messages      Json?    // [{speaker, speakerName, text, spokenAt}]
  createdAt     DateTime @default(now())
  updatedAt     DateTime @updatedAt

  @@index([patientId])
}
```

`NOT_RECORDED` is not saved. It is the answer when the patient has no row.

### 2.4 Use the same endpoint in RIS

RIS should show the same transcript in its Transcripts tab in place of the sample
messages. That is a RIS frontend task once Part 2 works.

## Answers to the decisions (2026-12-25)

| Question | Answer | Status |
|---|---|---|
| 1. Phone or app call? | A **phone call** to the patient, made from inside RIS. Jackie said intake makes the call in RIS, "when they answer the phone call" | Jackie to confirm (nobody asked them directly) |
| 2. Recording permission, and how is the patient told? | A short message at the start: "This call is being recorded" | Compliance must approve the wording and consent steps. California needs everyone on the call to agree |
| 3. Which speech-to-text service? | Not discussed. The backend team must pick one that signs a BAA | **Open. No real patient calls until it is signed** |
| 4. How long to keep audio and text? | **Text:** as long as the medical record (Jackie: "at least five years"). **Audio:** not kept once the transcript is saved | Compliance to confirm. Federal rule: 5 years after discharge; California: 7 |
| 5. `introCallComplete` automatic or manual? | Keep it **manual**. When the call ends, RIS asks "Mark intro call complete?" | Jackie to confirm |

What this means for the build:
- 2.1 uses a phone calling service, not the Agora app call.
- The service and the speech-to-text service both need a signed BAA before any real call.
- The backend never ticks `introCallComplete`. The RIS prompt in answer 5 is part of 2.1.

## How to check

Part 1:

1. Call the endpoint for a patient with no call. Expect `200`, `NOT_RECORDED`, `[]`.
2. Call it without a token (`401`), and as a user from another company (`403`).
3. Add a `READY` row for a test patient whose `introCallComplete` is true. In EMR open the
   patient → Patient Profile → Initial Contact → **Intro Call Details**. Expect the
   conversation, with staff on the left, the patient on the right, and correct local times.

Part 2:

1. Make an intro call from RIS to a test phone, talk for a minute and hang up.
2. Open the popup in EMR at once. Expect "Transcript in progress".
3. Click Refresh after a few minutes. Expect the conversation with the right speakers.
4. Make a call nobody answers. Expect no transcript for that call.
