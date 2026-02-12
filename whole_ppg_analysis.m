%% PPG Whole Data Analysis Script
% 
% PURPOSE:
%   This script performs heart rate variability (HRV) analysis on the complete
%   PPG dataset spanning all activities (from Baseline start to Improvisation end).
%   Unlike PPGanalysis.m which segments data by activity, this script analyzes
%   the entire recording period as one continuous dataset to provide more
%   accurate long-term HRV metrics in both time and frequency domains.
%
% REQUIREMENTS:
%   - PPG data files (PG, PI, PR) for both instructor and participant
%   - Timestamp file containing local timestamps for data segmentation
%   - PPG preprocessing functions in the MATLAB path (PPGbandpassfilter, HRV_freq)
%   - All data files should be in the current working directory
%
% WORKFLOW:
%   1. Load PPG data (PG/PI/PR) for both participants
%   2. Select which PPG signal type to use for analysis
%   3. Extract data from first Baseline timestamp to last Improvisation timestamp
%   4. Filter and synchronize data length between participants
%   5. Detect heartbeat peaks and calculate interbeat intervals
%   6. Calculate time-domain HRV metrics (SDNN, RMSSD, pNN50, etc.)
%   7. Calculate frequency-domain HRV metrics (VLF, LF, HF, LF/HF ratio)
%   8. Generate visualizations and export results to 'whole_data' folder
%
% OUTPUTS:
%   - 'whole_data' folder containing figures and analysis results
%   - .mat file with complete workspace
%   - .csv files with HRV summary statistics (time and frequency domain)
%
% NOTE:
%   Make sure to select the SAME PPG signal type (PG/PI/PR) that you used
%   in PPGanalysis.m for consistency across analyses.


clc;
clear;
close all;

%% String for Instructor and Participant EmotiBit Data
% Enter the prefix for your instructor's EmotiBit files (e.g., "instructor_emotibit_")
% This assumes that ALL instructor PG/PI/PR file names begin with the same prefix
instructor = input("Enter the instructor file prefix (e.g., 'instructor_emotibit_'): ", 's');
% Enter the prefix for your participant's EmotiBit files (e.g., "participant_emotibit_")
% This assumes that ALL participant PG/PI/PR file names begin with the same prefix
participant = input("Enter the participant file prefix (e.g., 'participant_emotibit_'): ", 's');

%% Loading Timestamps
% Enter the name of the file containing local timestamps
timestamp_file = input("Enter the timestamp file name (e.g., 'timestamps.xlsx'): ", 's');
timestamps = readmatrix(timestamp_file);
timestamps = round(timestamps(:,1));

%% Configuration Parameters
% Sampling frequency of the EmotiBit PPG sensor (Hz)
% EmotiBit can sample at 25 Hz or 100 Hz - enter the sampling rate for your data
fs = input("Enter the sampling frequency (25 or 100 Hz): ");
if isempty(fs) || (fs ~= 25 && fs ~= 100)
    warning('Invalid sampling frequency. Defaulting to 25 Hz.');
    fs = 25;
end

%% Peak Detection Parameters
% Minimum distance between peaks (in samples) for findpeaks function
% Adjust based on expected heart rate range and sampling frequency
% For 25 Hz: use 15 samples (~0.6s minimum between beats)
% For 100 Hz: use 60 samples (~0.6s minimum between beats)
peak_distance = round(0.6 * fs); % Minimum 0.6 seconds between peaks

%% Load PPG Data Files
% Load all three PPG signal types (PG, PI, PR) for both participants
% These files should be in your current working directory

% Instructor's PG/PI/PR Data
instructor_pg_data = readmatrix(append(instructor,"PG.csv"));
instructor_pi_data = readmatrix(append(instructor,"PI.csv"));
instructor_pr_data = readmatrix(append(instructor,"PR.csv"));

% Participant's PG/PI/PR Data
participant_pg_data = readmatrix(append(participant,"PG.csv"));
participant_pi_data = readmatrix(append(participant,"PI.csv"));
participant_pr_data = readmatrix(append(participant,"PR.csv"));

%% Select Instructor PPG Signal Type
% IMPORTANT: Choose the same signal type you used in PPGanalysis.m
disp("Choose the data array that you would like to use for the INSTRUCTOR:")
disp("1. instructor_pg_data")
disp("2. instructor_pi_data")
disp("3. instructor_pr_data")

% Get user input (1, 2, or 3) using the input() function
instructoruserChoice = input("Enter the number corresponding to the data array: ");

% Initialize instructor_ppg array based on the selected data array
instructor_ppg = [];

% Check the user's choice and copy the selected data array
if instructoruserChoice == 1
    instructor_ppg = instructor_pg_data;
elseif instructoruserChoice == 2
    instructor_ppg = instructor_pi_data;
elseif instructoruserChoice == 3
    instructor_ppg = instructor_pr_data;
else
    error("Invalid choice. Please select a number between 1 and 3.");
end

% Display a message indicating the selection
disp("Data array copied successfully to 'instructor_ppg'!")

%% Select Participant PPG Signal Type
% IMPORTANT: Choose the same signal type you used in PPGanalysis.m
disp("Choose the data array that you would like to use for the PARTICIPANT:")
disp("1. participant_pg_data")
disp("2. participant_pi_data")
disp("3. participant_pr_data")

% Get user input (1, 2, or 3) using the input() function
participantuserChoice = input("Enter the number corresponding to the data array: ");

% Initialize participant_ppg array based on the selected data array
participant_ppg = [];

% Check the user's choice and copy the selected data array
if participantuserChoice == 1
    participant_ppg = participant_pg_data;
elseif participantuserChoice == 2
    participant_ppg = participant_pi_data;
elseif participantuserChoice == 3
    participant_ppg = participant_pr_data;
else
    error("Invalid choice. Please select a number between 1 and 3.");
end

% Display a message indicating the selection
disp("Data array copied successfully to 'participant_ppg'!")

%% Prepare Data for Timestamp Indexing
% Round timestamp data to enable indexing by matching rounded timelapse values
instructor_ppg(:,1) = round(instructor_ppg(:,1));
participant_ppg(:,1) = round(participant_ppg(:,1));

% Preallocate arrays for storing timestamp indices
instructor_indices = [];
participant_indices = [];

% Find indices in the PPG data that correspond to each timestamp
for i = 1:length(timestamps)
    x = find(instructor_ppg(:,1) == timestamps(i));
    instructor_indices(i) = x(1); % Take first match (sampling at 25 Hz gives ~25 matches per second)
    z = find(participant_ppg(:,1) == timestamps(i));
    participant_indices(i) = z(1);
end

%% Apply Bandpass Filter to PPG Signals
% Filter both instructor and participant PPG data to remove noise and artifacts
% Bandpass filter parameters: filter_type=2 (Chebyshev Type II), order=4,
% cutoff frequencies: 0.25-4 Hz
% Note: Whole data analysis uses 0.25 Hz lower cutoff to reduce very low frequency drift in long recordings
instructorfiltPG = PPGbandpassfilter(instructor_ppg(:,8),2,4,fs,0.25,4);
participantfiltPG = PPGbandpassfilter(participant_ppg(:,8),2,4,fs,0.25,4);
instructor_ppg = [instructor_ppg instructorfiltPG];
participant_ppg = [participant_ppg participantfiltPG];

%% Create Folder for Whole Data Analysis
% Set working directory to new folder for storing whole data analysis results
folderName = 'whole_data';
if ~exist(folderName, 'dir')
    mkdir(folderName); % Create folder if it doesn't exist
end

cd(folderName) % Set folder as working directory
currentDir = pwd;
lastFileSepPos = find(currentDir == filesep, 1, 'last');
parentDir = currentDir(1:lastFileSepPos-1); % Extract parent directory path


%% Extract Complete Dataset
% Extract filtered data from first timestamp (Baseline start) to last timestamp (Improvisation end)
% Index 1 = Baseline start, Index 12 = Improvisation end (6 activities × 2 timestamps each)
instructor_data = instructor_ppg(instructor_indices(1):instructor_indices(12),9);
participant_data = participant_ppg(participant_indices(1):participant_indices(12),9);

%% Synchronize Data Length
% Crop datasets to match length if one is longer than the other
length_instructor = length(instructor_data);
length_participant = length(participant_data);

% Determine which array is longer
if length_instructor > length_participant
    longer_array = instructor_data;
    shorter_array = participant_data;
else
    longer_array = participant_data;
    shorter_array = instructor_data;
end

% Crop the longer array to match the length of the shorter array
cropped_longer_array = longer_array(1:length(shorter_array));

% Replace the original longer array with the cropped version
if length_instructor > length_participant
    instructor_data = cropped_longer_array;
else
    participant_data = cropped_longer_array;
end

%% Plot Complete PPG Data
% Visualize the full filtered PPG signals for both participants
figure('Position', get(0,'Screensize'))
hold on
plot((0:1/fs:(length(instructor_data)/fs-(1/fs)))/60,instructor_data)
plot((0:1/fs:(length(participant_data)/fs-(1/fs)))/60,participant_data)
hold off
legend('Instructor','Participant')
xlabel('Elapsed Time (min)')
title(append('Instructor and Participant',' ','Whole',' ','Data'))
exportgraphics(gcf,append('whole_data_',extractBefore(instructor,8),'_','instructor_participant','_raw_PPG.png'),'Resolution',300)
close

%% Detect Heartbeat Peaks
% Use findpeaks to detect heartbeat peaks in the complete filtered PPG signals
figure()
findpeaks(instructor_data,'MinPeakDistance',peak_distance)
title(append('Instructor',' ','Whole Data',' ','Peaks'))
savefig(append('whole_data_',instructor,'peaks.fig'))
close

figure()
findpeaks(participant_data,'MinPeakDistance',peak_distance)
title(append('Participant',' ','Whole',' ','Data',' ','Peaks'))
savefig(append('whole_data_',participant,'peaks.fig'))
close

[pks_i,locs_i] = findpeaks(instructor_data,'MinPeakDistance',peak_distance);
close
[pks_p,locs_p] = findpeaks(participant_data,'MinPeakDistance',peak_distance);
close

%% Calculate Interbeat Intervals
% Convert peak locations to interbeat intervals (IBI) in seconds
ibi_i = diff(locs_i)/fs;
ibi_p = diff(locs_p)/fs;

% Create and save histogram of IBI distribution
figure()
hold on
hist_inst = histogram(ibi_i(:),0:0.050:2);
hist_inst_values = hist_inst.Values;
hist_inst_bins = hist_inst.BinEdges;
hist_part = histogram(ibi_p(:),0:0.050:2);
hist_part_values = hist_part.Values;
hist_part_bins = hist_part.BinEdges;
hold off
legend('Instructor','Participant')
xlim([0 inf])
xlabel('Interbeat Interval (s)')
ylabel('Occurence')
title(append('Distribution of Interbeat Interval during',' ','Whole Data'))
savefig(append('whole_data_',extractBefore(instructor,8),'_','IBI_histogram.fig'))
close

%% Statistical Comparison of IBI Distributions
% Conduct 2-sample F-Test to compare variance in IBI between instructor and participant
[h,p,ci,stats] = vartest2(ibi_i,ibi_p);
save(append(extractBefore(instructor,8),'_',folderName,'_Fstats.mat'),'h','p','ci','stats')

%% Prepare Data for Time-Series Standard Deviation Plot
% Convert peak locations to seconds and combine with IBI data
locs_i_sec = locs_i/fs;
locs_i_sec(1,:) = [];
locs_combined_i = [locs_i_sec ibi_i];
locs_p_sec = locs_p/fs;
locs_p_sec(1,:) = [];
locs_combined_p = [locs_p_sec ibi_p];

%% Calculate Time Series of IBI Standard Deviation - Instructor
% Calculate standard deviation of IBI in 5-second sliding windows
time_seconds_i = locs_combined_i(:, 1);
interbeat_interval_i = locs_combined_i(:, 2);

window_size = 5; % Time window size in seconds
num_windows = floor(max(time_seconds_i) / window_size);

standard_deviation_array_i = zeros(num_windows, 1);
time_in_windows_i = zeros(num_windows, 1);

for w = 1:num_windows
    start_idx = (w - 1) * window_size + 1;
    end_idx = w * window_size;
    
    window_data = interbeat_interval_i(time_seconds_i >= start_idx & time_seconds_i <= end_idx);
    standard_deviation_array_i(w) = std(window_data);
    time_in_windows_i(w) = (start_idx + end_idx) / 2;
end

ibi_standard_deviation_data_array_i = [time_in_windows_i, standard_deviation_array_i];

%% Calculate Time Series of IBI Standard Deviation - Participant
% Calculate standard deviation of IBI in 5-second sliding windows
time_seconds_p = locs_combined_p(:, 1);
interbeat_interval_p = locs_combined_p(:, 2);

window_size = 5; % Time window size in seconds
num_windows = floor(max(time_seconds_p) / window_size);

standard_deviation_array_p = zeros(num_windows, 1);
time_in_windows_p = zeros(num_windows, 1);

for w = 1:num_windows
    start_idx = (w - 1) * window_size + 1;
    end_idx = w * window_size;
    
    window_data = interbeat_interval_p(time_seconds_p >= start_idx & time_seconds_p <= end_idx);
    standard_deviation_array_p(w) = std(window_data);
    time_in_windows_p(w) = (start_idx + end_idx) / 2;
end

ibi_standard_deviation_data_array_p = [time_in_windows_p, standard_deviation_array_p];

%% Plot IBI Standard Deviation Over Time
% Visualize how HRV (measured as SD of IBI) changes over the entire recording period
figure;
hold on
plot(ibi_standard_deviation_data_array_i(:, 1), ibi_standard_deviation_data_array_i(:, 2));
plot(ibi_standard_deviation_data_array_p(:, 1), ibi_standard_deviation_data_array_p(:, 2));
hold off
xlabel('Time (seconds)');
ylabel('Standard Deviation of Interbeat Interval');
title('Standard Deviation over Time in 5-second Windows');
legend('Instructor', 'Participant')
grid on;
savefig(append('whole_data_',extractBefore(instructor,8),'_','IBI_standard_deviation.fig'))
close

%% Calculate Heart Rate and Time-Domain HRV Metrics
% Convert interbeat intervals to heart rate in beats per minute (BPM)
intervals_i = diff(locs_i) / fs;  % Instructor beat-to-beat intervals in seconds
heartRate_i = 60 ./ intervals_i;   % Instructor heart rate in BPM
intervals_p = diff(locs_p) / fs;  % Participant beat-to-beat intervals in seconds
heartRate_p = 60 ./ intervals_p;   % Participant heart rate in BPM

% Save intervals and heart rate to data structures
PPG_instructor(i).intervals = intervals_i;
PPG_instructor(i).heartRate = heartRate_i;
PPG_participant(i).intervals = intervals_p;
PPG_participant(i).heartRate = heartRate_p;

% Calculate HRV metrics (time-domain) - see pages 130-134 in PPG Signal Analysis Book
% INSTRUCTOR
sdnn_i = std(intervals_i)*1000;     % SDNN: Standard deviation of NN intervals (ms)
diffnn_i = diff(intervals_i)*1000;   % Successive differences in ms
rmssd_i = rms(diffnn_i);  % RMSSD: Root mean square of successive differences
sdsd_i = std(diffnn_i);  % SDSD: Standard deviation of successive differences
nn50_i = length(find(abs(diffnn_i)>50)); % NN50: Number of successive differences > 50 ms
pnn50_i = nn50_i/length(intervals_i);  % pNN50: Proportion of NN50 divided by total intervals

% PARTICIPANT
sdnn_p = std(intervals_p)*1000;     % SDNN: Standard deviation of NN intervals (ms)
diffnn_p = diff(intervals_p)*1000;   % Successive differences in ms
rmssd_p = rms(diffnn_p);  % RMSSD: Root mean square of successive differences
sdsd_p = std(diffnn_p);  % SDSD: Standard deviation of successive differences
nn50_p = length(find(abs(diffnn_p)>50)); % NN50: Number of successive differences > 50 ms
pnn50_p = nn50_p/length(intervals_p);  % pNN50: Proportion of NN50 divided by total intervals

% Plot and save HRV comparison
figure()
hold on
plot(intervals_i)
plot(intervals_p)
hold off
legend('Instructor','Participant')
title('Whole Data Heart Rate Variability (seconds)')
savefig(append('whole_data_',extractBefore(instructor,8),'_','IBI.fig'))
close

% Store time-domain HRV metrics in summary arrays
instructor_ppg_summary(1) = sdnn_i;
participant_ppg_summary(1) = sdnn_p;
instructor_ppg_summary(2) = rmssd_i;
participant_ppg_summary(2) = rmssd_p;
instructor_ppg_summary(3) = sdsd_i;
participant_ppg_summary(3) = sdsd_p;
instructor_ppg_summary(4) = nn50_i;
participant_ppg_summary(4) = nn50_p;
instructor_ppg_summary(5) = pnn50_i;
participant_ppg_summary(5) = pnn50_p;

%% Calculate Frequency-Domain HRV Metrics
% Use HRV_freq function to calculate power spectral density in VLF, LF, and HF bands

% INSTRUCTOR: Calculate frequency-domain metrics
[VLF_i,LF_i,HF_i,ratio_LF_HF_i] = HRV_freq(intervals_i);
title('Instructor Whole Data Power Spectrum of Interbeat Intervals')
savefig('instructor_whole_data_IBI_power_spectrum.fig')
close

% PARTICIPANT: Calculate frequency-domain metrics
[VLF_p,LF_p,HF_p,ratio_LF_HF_p] = HRV_freq(intervals_p);
title('Participant Whole Data Power Spectrum of Interbeat Intervals')
savefig('participant_whole_data_IBI_power_spectrum.fig')
close

% Store frequency-domain HRV metrics in summary arrays
instructor_ppg_summary(6) = VLF_i;
participant_ppg_summary(6) = VLF_p;
instructor_ppg_summary(7) = LF_i;
participant_ppg_summary(7) = LF_p;
instructor_ppg_summary(8) = HF_i;
participant_ppg_summary(8) = HF_p;
instructor_ppg_summary(9) = ratio_LF_HF_i;
participant_ppg_summary(9) = ratio_LF_HF_p;

%% Export Results
% Export summary statistics to CSV files
% Columns: SDNN, RMSSD, SDSD, NN50, pNN50, VLF, LF, HF, LF/HF ratio
writematrix(instructor_ppg_summary,append(extractBefore(instructor,8),'_',folderName,'_instructor_summary_data.csv'))
writematrix(participant_ppg_summary,append(extractBefore(instructor,8),'_',folderName,'_participant_summary_data.csv'))

% Save complete workspace
save(append(extractBefore(instructor,8),'_',folderName,'.mat'))

% Return to parent directory
cd(parentDir);