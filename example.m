%% EXAMPLE - beta peak ratio and patient-controlled stimulation (Percept PC)
% Replace the three file names with Medtronic Percept PC session reports
% (JSON exports). No patient data are distributed with this code.

off_file = 'recording_OFF.json';     % BrainSense Survey, baseline (stimulation off)
on_file  = 'recording_ON.json';      % BrainSense Survey after stimulation
log_file = 'session_report.json';    % session report whose event log covers the period of interest

% off_file = fullfile(lfp, 'All', 'Evaluation 1.json');    % All, OFF (baseline)
% on_file  = fullfile(lfp, 'All', 'Evaluation 6.json');    % All, ON3
% log_file = fullfile(lfp, 'All', 'Usage history.json');   % event log, Feb-Oct 2026

%% 1. Monopolar spectra of one recording
S = read_survey_spectra(off_file);
disp(S(:, {'Hemisphere', 'Channel', 'Contact', 'Artifact'}))
plot_spectra(off_file);


%% 2. Peak ratio of every monopolar channel and its change (Eq. 1-2)
Soff = read_survey_spectra(off_file);
Son  = read_survey_spectra(on_file);
T = Soff(:, {'Hemisphere', 'Channel', 'Contact'});
T.R_off = nan(height(T), 1);
T.R_on  = nan(height(T), 1);
for i = 1:height(T)
    j = find(Son.Hemisphere == T.Hemisphere(i) & Son.Channel == T.Channel(i), 1);
    if isempty(j), continue; end
    Poff = beta_peak_ratio(Soff.Frequency{i}, Soff.Magnitude{i});
    Pon  = beta_peak_ratio(Son.Frequency{j},  Son.Magnitude{j});
    T.R_off(i) = Poff.Ratio;
    T.R_on(i)  = Pon.Ratio;
end
T.PctChange = (T.R_on - T.R_off) ./ T.R_off * 100;
disp(T)
fprintf('Mean %% change over all monopolar recordings: %+.1f %%\n', mean(T.PctChange, 'omitnan'));


%% 3. One channel, before vs after
out = plot_spectra_compare(off_file, on_file, 9, 'Labels', ["OFF" "ON"]);
% A level average:  plot_spectra_compare(off_file, on_file, ["Right" "L1"]);
% No true low-beta peak in the baseline spectrum:
%   plot_spectra_compare(off_file, on_file, 1, 'LowValueBefore', "median");


%% 4. Patient-controlled stimulation reconstructed from the event log
R = stimulation_bouts(log_file, 'Since', '2026-02-09');
disp(R.monthly)

% Summary over a period of complete months
first = "2026-03"; last = "2026-09";
inPeriod = @(s) extractBefore(string(s), 8) >= first & extractBefore(string(s), 8) <= last;
days  = R.daily(R.daily.FullDay & inPeriod(R.daily.Date), :);
bouts = R.bouts(~R.bouts.Open & inPeriod(string(datetime(R.bouts.Start, 'Format', 'yyyy-MM-dd'))), :);
fprintf('%s to %s: %d full days, %.2f +/- %.2f bouts per day; %d bouts of %.1f +/- %.1f min\n', ...
    first, last, height(days), mean(days.NBouts), std(days.NBouts), ...
    height(bouts), mean(bouts.DurationMin), std(bouts.DurationMin));
