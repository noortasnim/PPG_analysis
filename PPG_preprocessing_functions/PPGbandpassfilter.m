function [filtered_data] = PPGbandpassfilter(raw_data,filter_type,order,Fs,fL,fH)
%PPGbandpassfilter - Apply bandpass filter to PPG data
%
% DESCRIPTION:
%   Applies a digital bandpass filter to raw photoplethysmography (PPG) 
%   signals to remove baseline drift and high-frequency noise. Uses either
%   Butterworth or Chebyshev Type II filter design with zero-phase filtering.
%
% SYNTAX:
%   filtered_data = PPGbandpassfilter(raw_data,filter_type,order,Fs,fL,fH)
%
% INPUTS:
%   raw_data    - Raw PPG signal vector
%   filter_type - Filter design type: 1 = Butterworth, 2 = Chebyshev Type II
%   order       - Filter order (higher = steeper rolloff, typically 2-4)
%   Fs          - Sampling frequency in Hz (e.g., 25 Hz or 100 Hz for EmotiBit)
%   fL          - Lower cutoff frequency in Hz (e.g., 0.15 Hz)
%   fH          - Upper cutoff frequency in Hz (e.g., 4 Hz)
%
% OUTPUTS:
%   filtered_data - Filtered PPG signal (same length as raw_data)
%
% NOTES:
%   - Uses filtfilt for zero-phase filtering (no phase distortion)
%   - Chebyshev Type II has 20 dB stopband attenuation
%   - Typical cutoff frequencies for PPG: 0.15-4 Hz or 0.5-8 Hz
%
% EXAMPLE:
%   % Filter PPG data at 25 Hz with 0.15-4 Hz passband
%   filtered = PPGbandpassfilter(raw_ppg, 1, 2, 25, 0.15, 4);

Fn = Fs/2; % Nyquist frequency
switch filter_type
    case 1 % Butterworth filter
        [A,B,C,D] = butter(order,[fL fH]/Fn);
        [filter_SOS,g] = ss2sos(A,B,C,D);
        filtered_data = filtfilt(filter_SOS,g,raw_data);
    case 2 % Chebyshev Type II filter
        [A,B,C,D] = cheby2(order,20,[fL fH]/Fn);
        [filter_SOS,g] = ss2sos(A,B,C,D);
        filtered_data = filtfilt(filter_SOS,g,raw_data);
end
end