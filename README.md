# PPG Analysis for EmotiBit Data

This repository contains MATLAB scripts for analyzing photoplethysmography (PPG) data recorded from the [EmotiBit](https://www.emotibit.com) wearable sensor. The analysis pipeline processes PPG signals to extract heart rate variability (HRV) metrics in both time and frequency domains.

## Overview

The analysis tools are designed to process dyadic PPG data (instructor and participant) across multiple activity periods. Two main analysis scripts are provided:

1. **PPGanalysis.m** - Segments and analyzes PPG data by individual activities
2. **whole_ppg_analysis.m** - Analyzes the complete PPG recording as one continuous dataset

## Data Requirements

### Input Files
Your working directory should contain:
- **PPG data files** from EmotiBit sensor (three signal types per participant):
  - `[prefix]_PG.csv` - Photoplethysmography Green channel
  - `[prefix]_PI.csv` - Photoplethysmography Infrared channel  
  - `[prefix]_PR.csv` - Photoplethysmography Red channel
- **Timestamp file** (Excel or CSV format) containing local timestamps for activity segmentation

### Data Structure
- Data should be recorded from two participants (e.g., instructor and participant)
- The EmotiBit typically samples PPG at 25 Hz or 100 Hz
- Each PPG file should contain timestamped sensor readings
- The timestamp file should mark the start and end of each activity period

## Usage Instructions

### 1. Setup
1. Open MATLAB and navigate to this repository directory
2. Add the repository and the `PPG_preprocessing_functions` folder to your MATLAB path
3. Place all your data files in a single working directory
4. Navigate to that working directory in MATLAB

### 2. Running PPGanalysis.m

This script segments data by activities and calculates HRV metrics for each period.

**Steps:**
1. Run the script in MATLAB: `PPGanalysis`
2. When prompted, enter:
   - Sampling frequency (25 or 100 Hz - must match your data)
   - Instructor file prefix (e.g., `"instructor_emotibit_"`)
   - Participant file prefix (e.g., `"participant_emotibit_"`)
   - Timestamp file name (e.g., `"timestamps.xlsx"`)
3. Review the visualization of all PPG signal types (PG, PI, PR)
4. Select the best quality signal for the instructor (1, 2, or 3)
5. Select the best quality signal for the participant (1, 2, or 3)
6. The script will process all activities automatically

**Outputs:**
- Separate folders for each activity containing:
  - Peak detection figures
  - Raw PPG comparison plots
  - HRV time-series plots
  - IBI histogram and statistics
- Data files:
  - `.mat` files with processed data structures
  - `.csv` files with HRV summary statistics

### 3. Running whole_ppg_analysis.m

This script analyzes the entire recording period as one continuous dataset for more accurate long-term HRV assessment.

**Steps:**
1. Run the script in MATLAB: `whole_ppg_analysis`
2. Follow the same prompts as PPGanalysis.m:
   - Enter the same sampling frequency
   - Enter the same file prefixes
   - Enter the same timestamp file name
3. **Important:** Select the same PPG signal types you used in PPGanalysis.m

**Outputs:**
- `whole_data` folder containing:
  - Complete dataset visualizations
  - HRV time and frequency domain metrics
  - Power spectral density plots
  - `.mat` and `.csv` summary files

## Analysis Methods

### Signal Processing
1. **Signal Selection**: Choose from PG (green), PI (infrared), or PR (red) LED channels based on signal quality
2. **Filtering**: Bandpass filtering (typically 0.15-4 Hz) to remove baseline drift and high-frequency noise
3. **Peak Detection**: Identify heartbeat peaks using MATLAB's `findpeaks` function
4. **Synchronization**: Crop data to match lengths between instructor and participant

### HRV Metrics Calculated

**Time-Domain Metrics:**
- **SDNN**: Standard deviation of NN intervals (ms)
- **RMSSD**: Root mean square of successive differences (ms)
- **SDSD**: Standard deviation of successive differences (ms)
- **NN50**: Number of successive differences > 50 ms
- **pNN50**: Proportion of NN50 divided by total intervals

**Frequency-Domain Metrics** (whole_ppg_analysis.m only):
- **VLF**: Very low frequency power (0-0.04 Hz, ms²)
- **LF**: Low frequency power (0.04-0.15 Hz, ms²)
- **HF**: High frequency power (0.15-0.4 Hz, ms²)
- **LF/HF ratio**: Sympatho-vagal balance indicator

## Output File Structure

### Activity-Based Analysis (PPGanalysis.m)
```
Working_Directory/
├── Baseline/
│   ├── Baseline_[prefix]_peaks.fig
│   ├── Baseline_[prefix]_raw_PPG.png
│   ├── Baseline_[prefix]_IBI.fig
│   └── [prefix]_Baseline.mat
├── Eyegaze/
├── Conversation/
├── [other activities]/
├── [prefix]_instructor_datasets.mat
├── [prefix]_participant_datasets.mat
├── [prefix]_instructor_summary_data.csv
└── [prefix]_participant_summary_data.csv
```

### Whole Data Analysis (whole_ppg_analysis.m)
```
Working_Directory/
└── whole_data/
    ├── whole_data_[prefix]_raw_PPG.png
    ├── instructor_whole_data_IBI_power_spectrum.fig
    ├── participant_whole_data_IBI_power_spectrum.fig
    ├── [prefix]_whole_data.mat
    ├── [prefix]_whole_data_instructor_summary_data.csv
    └── [prefix]_whole_data_participant_summary_data.csv
```

## CSV Output Format

### Activity-Based Summary (6 rows, one per activity)
Row order: Baseline, Eyegaze, Conversation, Follow, Lead, Improvisation

Columns: SDNN (ms), RMSSD (ms), SDSD (ms), NN50, pNN50

### Whole Data Summary (1 row)
Columns: SDNN (ms), RMSSD (ms), SDSD (ms), NN50, pNN50, VLF (ms²), LF (ms²), HF (ms²), LF/HF ratio

## Functions

The `PPG_preprocessing_functions` folder contains helper functions:

- **PPGbandpassfilter.m** - Bandpass filtering for PPG signals
- **PPGhighpassfilter.m** - Highpass filtering to remove baseline drift
- **PPGlowpassfilter.m** - Lowpass filtering to remove high-frequency noise
- **HRV_freq.m** - Frequency-domain HRV analysis using Welch's method

## Notes

- The scripts assume activities are defined as: Baseline, Eyegaze, Conversation, Participant Follows, Participant Leads, Improvisation
- Each activity has a start and end timestamp (12 timestamps total for 6 activities)
- Signal quality can vary between PG/PI/PR channels - always visually inspect before selecting
- For consistent results, use the same PPG channel selection across both analysis scripts
- The whole data analysis provides more accurate long-term HRV metrics compared to short activity segments

## References

- HRV calculations based on standard guidelines from PPG Signal Analysis literature
- Frequency-domain analysis uses Welch's power spectral density method with cubic spline interpolation

**Key Reference:**
Elhendi, M. (2023). PPG SIGNAL ANALYSIS: An introduction using matlab. CRC PRESS.

