# percept-ecs-beta

MATLAB functions accompanying the Brief Communication *Anatomo-functional rationale of epidural stimulation of non-motor
regions of the motor cortex to treat chronic neuropathic pain*.

They read local field potential (LFP) spectra recorded by a Medtronic Percept PC
(BrainSense Survey) through an epidural cortical paddle, compute the ratio of the low-beta
to the high-beta peak amplitude, and reconstruct the stimulation delivered when the patient
switches stimulation on and off.

## Functions

| File | Purpose |
|---|---|
| `read_survey_spectra.m` | Monopolar spectra of a BrainSense Survey (Percept PC JSON export): one row per recording, contact numbers 0-15 and level averages L1/L2 |
| `beta_peak_ratio.m` | Low-beta (10-20 Hz) and high-beta (20-30 Hz) peak amplitudes and their ratio R (Eq. 1) |
| `plot_spectra.m` | All monopolar spectra of one recording, with band peaks and R |
| `plot_spectra_compare.m` | One channel in two recordings (e.g. OFF vs ON), overlaid, with R and its % change (Eq. 2) |
| `stimulation_bouts.m` | Stimulation bouts reconstructed from the device's switch-on/off log, per day and per month |
| `example.m` | The functions called in order on user-supplied files |

## Methods implemented

- **Peak detection.** Local maxima are detected once over the whole spectrum (`findpeaks`,
  0 Hz excluded); the peak of a band is the largest local maximum inside the band (limits
  included), so that peaks close to a band limit are not missed. If a band has no local
  maximum, the in-band sample closest to the band's median magnitude is used instead and
  flagged (same rule for every spectrum).
- **Ratio.** R = P(β<sub>low</sub>) / P(β<sub>high</sub>) (Eq. 1); change from baseline
  %ΔR = (R<sub>ON</sub> − R<sub>OFF</sub>) / R<sub>OFF</sub> × 100 (Eq. 2).
- **Patient-controlled stimulation.** Each switch-on starts with an ON phase of the programmed
  cycling (ON = 120 min, OFF = 40 min); a switch-on of D minutes is divided into
  K = ⌈D/160⌉ bouts, the k-th spanning [160k, min(160k + 120, D)] min after the switch-on.


## Requirements

MATLAB R2025a (developed and tested), Signal Processing Toolbox (`findpeaks`).
No data are included: the functions run on any Percept PC session-report JSON export.
Patient recordings are available from the corresponding author upon reasonable request.

## Usage

```matlab
S = read_survey_spectra('recording.json');               % spectra
P = beta_peak_ratio(S.Frequency{1}, S.Magnitude{1});     % peaks and ratio of one channel
plot_spectra_compare('off.json', 'on.json', 9, 'Labels', ["OFF" "ON"]);
R = stimulation_bouts('session_report.json', 'Since', '2026-02-09');
```

See `example.m` for a complete run.

## Citation

If you use this code, please cite the article.

## Licence

MIT (see `LICENSE`).
