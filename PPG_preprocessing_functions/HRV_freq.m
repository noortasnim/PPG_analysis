function [VLF,LF,HF,ratio_LF_HF] = HRV_freq(intervals)
%HRV_freq - Calculate frequency-domain HRV parameters using Welch's method
%
% DESCRIPTION:
%   Calculates frequency-domain heart rate variability (HRV) parameters 
%   from interbeat intervals using the Welch power spectral density method.
%   The function performs cubic spline interpolation and computes power in
%   three frequency bands: VLF (very low frequency), LF (low frequency), 
%   and HF (high frequency).
%
% SYNTAX:
%   [VLF,LF,HF,ratio_LF_HF] = HRV_freq(intervals)
%
% INPUTS:
%   intervals - Vector of interbeat intervals in seconds
%               Calculate from PPG peak locations: diff(locs)/fs
%
% OUTPUTS:
%   VLF          - Total spectral power in VLF band (0-0.04 Hz) in ms^2
%   LF           - Total spectral power in LF band (0.04-0.15 Hz) in ms^2
%   HF           - Total spectral power in HF band (0.15-0.4 Hz) in ms^2
%   ratio_LF_HF  - Ratio of LF to HF power (sympatho-vagal balance indicator)
%
% NOTES:
%   - Uses cubic spline interpolation at 4 Hz
%   - Generates a power spectrum plot showing VLF, LF, and HF bands
%   - Based on standard HRV frequency-domain analysis methods
%
% EXAMPLE:
%   % After detecting peaks in filtered PPG signal
%   [pks,locs] = findpeaks(filtered_ppg,'MinPeakDistance',15);
%   intervals = diff(locs)/25;  % assuming fs=25 Hz
%   [VLF,LF,HF,ratio] = HRV_freq(intervals);
%% Interpolation
% Resample interbeat intervals at 4 Hz using cubic spline interpolation
f_interpolation = 4;
t = zeros(1,length(intervals));
for j = 1:1:length(intervals)
    t(j) = sum(intervals(1:j));
end
t2 = t(1):1/f_interpolation:t(length(t)); % Time values for interpolation
y = interp1(t,intervals,t2','spline')'; % Cubic spline interpolation

%% Power Spectral Density
% Calculate power spectral density using Welch's method
y1=y-mean(y); % Remove mean
NFFT = max(256,2^nextpow2(length(y1))); % Number of FFT points
[pxx, f] = pwelch(y1,length(t2),length(t2)/2,(NFFT*2)-1,f_interpolation);

%% Calculate HRV Frequency-Domain Metrics
% Define frequency bands based on HRV standards
f_VLF = [0 0.04]; % VLF: Very low frequency band
f_LF = [0.04 0.15]; % LF: Low frequency band (sympathetic + parasympathetic)
f_HF = [0.15 0.4]; % HF: High frequency band (parasympathetic)

% Calculate total power in each band using trapezoidal integration
VLF = trapz(f(f>=f_VLF(1)&f<=f_VLF(2)),pxx(f>=f_VLF(1)&f<=f_VLF(2)))*1e6; % Units: ms^2
LF = trapz(f(f>=f_LF(1)&f<=f_LF(2)),pxx(f>=f_LF(1)&f<=f_LF(2)))*1e6; % Units: ms^2
HF = trapz(f(f>=f_HF(1)&f<=f_HF(2)),pxx(f>=f_HF(1)&f<=f_HF(2)))*1e6; % Units: ms^2
ratio_LF_HF = LF/HF;

%% Plot Power Spectrum
% Generate plot showing power distribution across frequency bands
figure;
plot(f(f>=f_VLF(1)&f<=f_VLF(2)),pxx(f>=f_VLF(1)&f<=f_VLF(2)),'color','k');
hold on
plot(f(f>=f_LF(1)&f<=f_LF(2)),pxx(f>=f_LF(1)&f<=f_LF(2)),'color','r');
plot(f(f>=f_HF(1)&f<=f_HF(2)),pxx(f>=f_HF(1)&f<=f_HF(2)),'color','b');
ylim([0 20])
xlabel('Frequency (Hz)')
ylabel('Power (ms^2)')
set(gca,'XTick',[0, 0.04, 0.15, 0.4]);
set(gca,'XTicklabel',{'0','0.04','0.15','0.4'});

end