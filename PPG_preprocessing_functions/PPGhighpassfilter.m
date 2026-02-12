function [filtered_data] = PPGhighpassfilter(raw_data,filter_type,order,Fs,fc)
%PPGhighpassfilter - Apply highpass filter to PPG data
%
% DESCRIPTION:
%   Applies a digital highpass filter to raw photoplethysmography (PPG)
%   signals to remove baseline drift and low-frequency artifacts. Uses either
%   Butterworth or Chebyshev Type II filter design with zero-phase filtering.
%
% SYNTAX:
%   filtered_data = PPGhighpassfilter(raw_data,filter_type,order,Fs,fc)
%
% INPUTS:
%   raw_data    - Raw PPG signal vector
%   filter_type - Filter design type: 1 = Butterworth, 2 = Chebyshev Type II
%   order       - Filter order (higher = steeper rolloff, typically 2-4)
%   Fs          - Sampling frequency in Hz (e.g., 25 Hz for EmotiBit)
%   fc          - Cutoff frequency in Hz (typically 0.5-12 Hz for Chebyshev II)
%
% OUTPUTS:
%   filtered_data - Filtered PPG signal (same length as raw_data)
%
% NOTES:
%   - Uses filtfilt for zero-phase filtering (no phase distortion)
%   - Chebyshev Type II has 20 dB stopband attenuation
%   - Removes frequencies below fc (baseline drift)
%
% EXAMPLE:
%   % Remove baseline drift below 0.5 Hz
%   filtered = PPGhighpassfilter(raw_ppg, 1, 2, 25, 0.5);

Fn = Fs/2; % Nyquist frequency
switch filter_type
    case 1 % Butterworth filter
        [A,B,C,D] = butter(order,fc/Fn,'high');
        [filter_SOS,g] = ss2sos(A,B,C,D);
        filtered_data = filtfilt(filter_SOS,g,raw_data);
    case 2 % Chebyshev Type II filter
        [A,B,C,D] = cheby2(order,20,fc/Fn,'high');
        [filter_SOS,g] = ss2sos(A,B,C,D);
        filtered_data = filtfilt(filter_SOS,g,raw_data);
end
end