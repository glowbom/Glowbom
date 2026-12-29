# Quiz project book

## Why Quiz exists

People can practice a topic they know and turn the same small game into a lesson for someone else. A round starts as soon as a player chooses a topic. Explanations make a wrong answer a chance to learn.

## Decisions to preserve

- Each topic has one current round per version. Keep the exact order on reload so a shuffled question still points to the right answer.
- Instant feedback locks the first choice. End-of-round feedback allows a player to revise the current answer before moving on.
- Count one point per correct choice. The goal is a practice target.
- Save settings and progress separately. A preview is temporary. A saved copy starts fresh and leaves the original round intact.
- Shared files contain the question set and answer key. Keep scores and player selections on the device. Anyone with the file can read the answers, so use Quiz for practice and play.

## Check a change

Run the [tests and build](../README.md#run-test-and-build). Answer a question, switch topics, reload and resume. Check a wrong answer and a perfect score. Retry a completed round. Preview Orbit Club, cancel it, then save it as a copy. Switch back and check that the original still opens where you left it. Test a long question on a narrow screen and try keyboard navigation in both appearances.
