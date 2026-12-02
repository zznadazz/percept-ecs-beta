function out = plot_spectra_compare(json_before, json_after, channel, varargin)
%PLOT_SPECTRA_COMPARE  One monopolar channel in two recordings, overlaid.
%
%   out = PLOT_SPECTRA_COMPARE(json_before, json_after, channel) overlays
%   the spectrum of one channel in two Percept PC recordings (e.g. OFF and
%   ON), marks the low- and high-beta peaks of each, and gives the peak
%   ratios and their change:
%
%       %dR = (R_after - R_before) / R_before x 100               (Eq. 2)
%
%   channel    contact number 0-15, or a level average given as
%              ["Left" "L1"], ["Right" "L2"], ...
%
%   out = PLOT_SPECTRA_COMPARE(..., Name, Value) options:
%       'Labels'         legend labels, default ["Before" "After"]
%       'LowValueBefore' "peak" (default) | "median": low-beta value of the
%                        "before" spectrum (see BETA_PEAK_RATIO)
%       'LowBand', 'HighBand'   bands (Hz), default [10 20] and [20 30]
%       'XLim'           frequency range shown (Hz), default [0 60]
%
%   Returns a struct with fields Before and After (BETA_PEAK_RATIO
%   outputs), PctChange and the figure handle Figure.
%
%   Example
%       out = plot_spectra_compare('off.json', 'on.json', 9, 'Labels', ["OFF" "ON3"]);
%
%   See also READ_SURVEY_SPECTRA, BETA_PEAK_RATIO, PLOT_SPECTRA.

    p = inputParser;
    addParameter(p, 'Labels', ["Before" "After"]);
    addParameter(p, 'LowValueBefore', "peak");
    addParameter(p, 'LowBand', [10 20]);
    addParameter(p, 'HighBand', [20 30]);
    addParameter(p, 'XLim', [0 60]);
    parse(p, varargin{:});
    opt = p.Results;
    bands = {'LowBand', opt.LowBand, 'HighBand', opt.HighBand};

    [fB, mB, name] = channel_spectrum(read_survey_spectra(json_before), channel);
    [fA, mA]       = channel_spectrum(read_survey_spectra(json_after), channel);
    out.Before = beta_peak_ratio(fB, mB, bands{:}, 'LowValue', opt.LowValueBefore);
    out.After  = beta_peak_ratio(fA, mA, bands{:});
    out.PctChange = (out.After.Ratio - out.Before.Ratio) / out.Before.Ratio * 100;

    sel = fB <= opt.XLim(2);
    ymax = max([mB(sel), mA(fA <= opt.XLim(2))]) * 1.15;
    out.Figure = figure('Color', 'w', 'Position', [80 80 900 550]);
    ax = axes(out.Figure); hold(ax, 'on');
    patch(ax, opt.LowBand([1 2 2 1]), [0 0 ymax ymax], [0.83 0.92 0.97], 'EdgeColor', 'none', ...
        'DisplayName', '\beta_{low}');
    patch(ax, opt.HighBand([1 2 2 1]), [0 0 ymax ymax], [0.98 0.88 0.77], 'EdgeColor', 'none', ...
        'DisplayName', '\beta_{high}');
    plot(ax, fB, mB, '-', 'Color', [0.55 0.55 0.55], 'LineWidth', 1.5, 'DisplayName', char(opt.Labels(1)));
    plot(ax, fA, mA, 'k-', 'LineWidth', 1.8, 'DisplayName', char(opt.Labels(2)));
    mark_peaks(ax, out.Before, 'o');
    mark_peaks(ax, out.After, 'd');
    xlim(ax, opt.XLim); ylim(ax, [0 ymax]);
    xlabel(ax, 'Frequency (Hz)'); ylabel(ax, 'Magnitude (\muVp)');
    legend(ax, 'Location', 'northeast', 'Box', 'off');
    title(ax, sprintf('%s   R: %s %.2f, %s %.2f (%+.0f %%)', name, opt.Labels(1), out.Before.Ratio, ...
        opt.Labels(2), out.After.Ratio, out.PctChange), 'FontWeight', 'normal');
end

function [f, m, name] = channel_spectrum(S, channel)
    if isnumeric(channel)
        i = find(S.Contact == channel, 1);
        name = sprintf('Contact %d (%s %s)', channel, S.Hemisphere(i), S.Channel(i));
    else
        channel = string(channel);
        i = find(S.Hemisphere == channel(1) & S.Channel == channel(2), 1);
        name = sprintf('%s %s', channel(1), channel(2));
    end
    if isempty(i)
        error('plot_spectra_compare:noChannel', 'Channel not found in the recording.');
    end
    f = S.Frequency{i}; m = S.Magnitude{i};
end

function mark_peaks(ax, P, marker)
    plot(ax, P.LowFreq, P.LowAmp, marker, 'MarkerFaceColor', [0 0.45 0.70], 'MarkerEdgeColor', 'k', ...
        'MarkerSize', 8, 'HandleVisibility', 'off');
    plot(ax, P.HighFreq, P.HighAmp, marker, 'MarkerFaceColor', [0.84 0.37 0], 'MarkerEdgeColor', 'k', ...
        'MarkerSize', 8, 'HandleVisibility', 'off');
    text(ax, P.LowFreq, P.LowAmp, sprintf('  %.1f Hz, %.1f \\muVp', P.LowFreq, P.LowAmp), ...
        'Color', [0 0.35 0.55], 'VerticalAlignment', 'bottom');
    text(ax, P.HighFreq, P.HighAmp, sprintf('  %.1f Hz, %.1f \\muVp', P.HighFreq, P.HighAmp), ...
        'Color', [0.66 0.29 0], 'VerticalAlignment', 'bottom');
end
