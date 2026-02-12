%% PPG Activity Data Analysis Script
% 
% PURPOSE:
%   This script analyzes photoplethysmography (PPG) data recorded from the
%   EmotiBit sensor during multiple activities. It processes PPG signals for
%   two participants (instructor and participant) and calculates heart rate
%   variability (HRV) metrics for each activity period.
%
% REQUIREMENTS:
%   - PPG data files (PG, PI, PR) for both instructor and participant
%   - Timestamp file containing local timestamps for activity segmentation
%   - PPG preprocessing functions in the MATLAB path (PPGbandpassfilter, etc.)
%   - All data files should be in the current working directory
%
% WORKFLOW:
%   1. Load PPG data (PG/PI/PR) for both participants
%   2. Select which PPG signal type to use for analysis
%   3. Filter and segment data based on activity timestamps
%   4. Detect heartbeat peaks and calculate interbeat intervals
%   5. Calculate time-domain HRV metrics (SDNN, RMSSD, pNN50, etc.)
%   6. Generate visualizations and export results to activity folders
%
% OUTPUTS:
%   - Activity folders containing figures and analysis results
%   - .mat files with processed data structures
%   - .csv files with HRV summary statistics
%
% NOTE:
%   This script processes data interactively. You will be prompted to:
%   - Enter file name prefixes for instructor and participant data
%   - Enter the timestamp file name
%   - Select which PPG signal type (PG/PI/PR) to use for each participant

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
activity = ["Baseline" "Eyegaze" "Conversation" "Participant Follows" "Participant Leads" "Improvisation"];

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

%% Visualize All PPG Signals for Quality Check
% Plot all three signal types for both participants to assess signal quality
% and help decide which signal to use for analysis
figure('Position', get(0,'Screensize'))
tiledlayout(3,2)
nexttile
plot(instructor_pg_data(:,1),instructor_pg_data(:,8))
title('Instructor PG Data')
nexttile
plot(participant_pg_data(:,1),participant_pg_data(:,8))
title('Participant PG Data')
nexttile
plot(instructor_pi_data(:,1),instructor_pi_data(:,8))
title('Instructor PI Data')
nexttile
plot(participant_pi_data(:,1),participant_pi_data(:,8))
title('Participant PI Data')
nexttile
plot(instructor_pr_data(:,1),instructor_pr_data(:,8))
title('Instructor PR Data')
nexttile
plot(participant_pr_data(:,1),participant_pr_data(:,8))
title('Participant PR Data')
exportgraphics(gcf,append(extractBefore(instructor, 8),'_dyad_raw_emotibit_graphs.png'),'Resolution',300)

%% Select Instructor PPG Signal Type
% Choose which PPG signal (PG, PI, or PR) provides the best quality for the instructor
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
% Choose which PPG signal (PG, PI, or PR) provides the best quality for the participant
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

close all % Close the raw emotibit figure that was initially opened for data quality check

%% Prepare Data for Activity Segmentation
% Round timestamp data to enable indexing by matching rounded timelapse values
instructor_ppg(:,1) = round(instructor_ppg(:,1));
participant_ppg(:,1) = round(participant_ppg(:,1));

% Preallocate arrays for storing timestamp indices
instructor_indices = [];
participant_indices = [];

% Find indices in the PPG data that correspond to each timestamp
% Each activity has a start and end timestamp
for i = 1:length(timestamps)
    x = find(instructor_ppg(:,1) == timestamps(i));
    instructor_indices(i) = x(1); % Take first match (sampling at 25 Hz gives ~25 matches per second)
    z = find(participant_ppg(:,1) == timestamps(i));
    participant_indices(i) = z(1);
end

%% Apply Bandpass Filter to PPG Signals
% Filter both instructor and participant PPG data to remove noise and artifacts
% Bandpass filter parameters: filter_type=2 (Chebyshev Type II), order=4,
% cutoff frequencies: 0.15-4 Hz
% Note: Activity-based analysis uses 0.15 Hz lower cutoff to capture slower HRV changes within short segments
instructorfiltPG = PPGbandpassfilter(instructor_ppg(:,8),2,4,fs,0.15,4);
participantfiltPG = PPGbandpassfilter(participant_ppg(:,8),2,4,fs,0.15,4);
instructor_ppg = [instructor_ppg instructorfiltPG];
participant_ppg = [participant_ppg participantfiltPG];

%% Process Each Activity
% Loop through all activities and perform analysis on each segment
for i = 1:length(activity)

    %% Create Activity Folder
    % Set working directory to new folder with activity name
    folderName = activity(i);
    if ~exist(folderName, 'dir')
        mkdir(folderName); % Create activity folder if it doesn't exist
    end

    cd(folderName) % Set activity folder as working directory
    currentDir = pwd; % Get path of current working directory
    lastFileSepPos = find(currentDir == filesep, 1, 'last');
    parentDir = currentDir(1:lastFileSepPos-1); % Extract path preceding activity folder

    %% Extract Activity Data
    % Save original indexed data for this activity
    og_instructor_data = instructor_ppg(instructor_indices(i*2-1):instructor_indices(i*2),8);
    og_participant_data = participant_ppg(participant_indices(i*2-1):participant_indices(i*2),9);
    PPG_instructor(i).orig_data = og_instructor_data;
    PPG_participant(i).orig_data = og_participant_data;

    % Index filtered data for this activity
    instructor_data = instructor_ppg(instructor_indices(i*2-1):instructor_indices(i*2),9);
    participant_data = participant_ppg(participant_indices(i*2-1):participant_indices(i*2),9);
    PPG_instructor(i).filt_data = instructor_data;
    PPG_participant(i).filt_data = participant_data;

    %% Synchronize Data Length
    % Crop datasets to match length if one is longer than the other
    length_instructor = length(instructor_data);
    length_participant = length(participant_data);

    % Determine which array is longer and which is shorter
    if length_instructor > length_participant
        longer_array = instructor_data;
        shorter_array = participant_data;
    else
        longer_array = participant_data;
        shorter_array = instructor_data;
    end
    
    % Crop the longer array to match the length of the shorter array
    cropped_longer_array = longer_array(1:length(shorter_array));
    
    % Replace the original longer_array with the cropped version
    if length_instructor > length_participant
        instructor_data = cropped_longer_array;
    else
        participant_data = cropped_longer_array;
    end

    PPG_instructor(i).crop_data = instructor_data;
    PPG_participant(i).crop_data = participant_data;

    %% Optional: Fine-Tune Data by Clipping Beginning/End
    % Uncomment these lines to remove first and last 10 seconds (250 samples) from each activity
    % This can help remove transition artifacts at the start/end of activities
    % 
    % instructor_data(1:250, :) = []; % Remove first 10 seconds
    % participant_data(1:250, :) = []; % Remove first 10 seconds
    % 
    % instructor_data(end-249:end, :) = []; % Remove last 10 seconds
    % participant_data(end-249:end, :) = []; % Remove last 10 seconds


    %% Plot Raw PPG Data
    figure('Position', get(0,'Screensize'))
    hold on
    plot(instructor_data)
    plot(participant_data)
    hold off
    legend('Instructor','Participant')
    xticks([0 1000 2000 3000 4000 5000 6000 7000 8000 9000 10000])
    xticklabels({'0','40','80','120','160','200','240','280','320','360','400'})
    xlabel('Elapsed Time (s)')
    title(append('Instructor and Participant',' ',activity(i)))
    exportgraphics(gcf,append(activity(i),'_',extractBefore(instructor,8),'_','instructor_participant','_raw_PPG.png'),'Resolution',300)
    close

    %% Detect Heartbeat Peaks
    % Use findpeaks to detect heartbeat peaks in the filtered PPG signals
    % Save peak detection figures for quality control
    figure()
    findpeaks(instructor_data,'MinPeakDistance',peak_distance)
    title(append('Instructor',' ',activity(i),' ','Peaks'))
    savefig(append(activity(i),'_',instructor,'_peaks.fig'))
    close
    
    figure()
    findpeaks(participant_data,'MinPeakDistance',peak_distance)
    title(append('Participant',' ',activity(i),' ','Peaks'))
    savefig(append(activity(i),'_',participant,'_peaks.fig'))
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
    title(append('Distribution of Interbeat Interval during',' ',activity(i)))
    savefig(append(activity(i),'_',extractBefore(instructor,8),'_','IBI_histogram.fig'))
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
    % Visualize how HRV (measured as SD of IBI) changes over the activity duration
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
    savefig(append(activity(i),'_',extractBefore(instructor,8),'_','IBI_standard_deviation.fig'))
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
    title(append(activity(i),'Heart Rate Variability (seconds)'))
    savefig(append(activity(i),'_',extractBefore(instructor,8),'_','IBI.fig'))
    close

    % Store HRV metrics in summary arrays
    instructor_ppg_summary(i,1) = sdnn_i;
    participant_ppg_summary(i,1) = sdnn_p;
    instructor_ppg_summary(i,2) = rmssd_i;
    participant_ppg_summary(i,2) = rmssd_p;
    instructor_ppg_summary(i,3) = sdsd_i;
    participant_ppg_summary(i,3) = sdsd_p;
    instructor_ppg_summary(i,4) = nn50_i;
    participant_ppg_summary(i,4) = nn50_p;
    instructor_ppg_summary(i,5) = pnn50_i;
    participant_ppg_summary(i,5) = pnn50_p;

    % Save activity workspace
    save(append(extractBefore(instructor,8),'_',folderName,'.mat'))

    % Return to parent directory
    cd(parentDir);

end

%% Export Final Results
% Save processed data structures and summary statistics to files
currentFolder = pwd;
[~, folderName, ~] = fileparts(currentFolder);

% Export the instructor data structure
save(append(extractBefore(instructor,8),'_',folderName,'_instructor_datasets.mat'),'PPG_instructor',"instructoruserChoice")

% Export the participant data structure
save(append(extractBefore(instructor,8),'_',folderName,'_participant_datasets.mat'),'PPG_participant',"participantuserChoice")

% Export instructor summary statistics to CSV
% Rows: Activities (Baseline, Eyegaze, Conversation, Follow, Lead, Improv)
% Columns: SDNN, RMSSD, SDSD, NN50, pNN50
writematrix(instructor_ppg_summary,append(extractBefore(instructor,8),'_',folderName,'_instructor_summary_data.csv'))

% Export participant summary statistics to CSV
writematrix(participant_ppg_summary,append(extractBefore(instructor,8),'_',folderName,'_participant_summary_data.csv'))

