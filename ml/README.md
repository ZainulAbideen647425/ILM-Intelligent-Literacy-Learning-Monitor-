# ILM screening models

Feature extraction and scoring live in `backend/ilm_ml/` (the server uses
them); this folder trains the model.

```bash
pip install -r backend/requirements.txt scikit-learn
python ml/train.py --synthetic 1500        # pipeline check, made-up sessions
python ml/train.py --data labelled.csv     # real pilot data
```

`train.py` writes `backend/ilm_ml/model.json` and `ml/reports/metrics-*.json`.
After a new model is committed and deployed, re-score with
`python manage.py score_sessions --all`.

## What is measured

No speech recognition yet, so the model sees **timing and fluency**, not
whether words were right: seconds and strokes per dictation word,
hesitation while writing (finger off the screen, long gaps), uneven speed
and letter size, empty words; rapid-naming time; pauses per second in word
lists and passages; how long before the child answers sound games; missed
answers. Grade is included because younger children are slower.

## Models

Three logistic regressions: writing only (Spelling gauge), reading only
(Reading gauge) and both together (the signal). Thresholds are chosen on a
validation split: **follow up** at the best balance of sensitivity and
specificity (Youden's J), **watch** lower to catch more children without
listing more than 40% of the class. Test-split metrics include results by
writing hand so left-handed children are not flagged more.

## Current model: synthetic only

`backend/ilm_ml/synthetic.py` makes sessions with raw strokes and raw WAV
audio for children of grades 1–5: about 15% at risk (from mild to marked),
10% with slow handwriting only, 12% left-handed, varying room noise, and 4%
of labels flipped to imitate clinician disagreement. On 300 held-out
sessions: ROC-AUC 0.84 (writing 0.73, reading 0.83); at follow-up,
sensitivity 0.69 and specificity 0.87.

These numbers only show the pipeline works end to end. **They say nothing
about real children.** The dashboard shows a prototype notice while this
model is in use.

## Real training (after the pilot)

1. Pilot sessions upload to the server as usual.
2. `python manage.py export_features features.csv` (no names; random ids).
3. The clinician fills `label`: 1 = needs follow-up, 0 = typical.
4. `python ml/train.py --data features.csv` (needs at least 40 labelled
   sessions, 8 of each kind; many more for trustworthy numbers).
5. Commit `model.json`, deploy, `score_sessions --all`.

Next steps once audio is labelled: Urdu/English speech recognition for
reading accuracy (words correct per minute) and a stroke-sequence CNN-LSTM
for handwriting, added as extra features to the same pipeline.
