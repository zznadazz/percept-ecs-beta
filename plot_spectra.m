function fig = plot_spectra(json_file, varargin)
%PLOT_SPECTRA  All monopolar spectra of one Percept PC BrainSense Survey.
%
%   fig = PLOT_SPECTRA(json_file) draws one panel per monopolar recording
%   (left lead on the top two rows, right lead on the bottom two), with the
%   low- and high-beta bands shaded, their peaks marked and the peak ratio
%   R = P_low / P_high in each panel title.
%
%   fig = PLOT_SPECTRA(..., Name, Value) options:
%       'LowBand', 'HighBand'   bands (Hz), default [10 20] and [20 30]
%       'XLim'                  frequency range shown (Hz), default [0 60]
%       'Title'                 figure title, default = file name
%
%   See also READ_SURVEY_SPECTRA, BETA_PEAK_RATIO, PLOT_SPECTRA_COMPARE.

    p = inputParser;
    addParameter(p, 'LowBand', [10 20]);
    addParameter(p, 'HighBand', [20 30]);
    addParameter(p, 'XLim', [0 60]);
    addParameter(p, 'Title', "");
    parse(p, varargin{:});
    opt = p.Results;

    S = read_survey_spectra(json_file);
    order = ["0" "1A" "1B" "1C" "2A" "2B" "2C" "3" "L1" "L2" ...
             "8" "9A" "9B" "9C" "10A" "10B" "10C" "11" "L1" "L2"];
    hemis = [repmat("Left", 1, 10), repmat("Right", 1, 10)];

    fig = figure('Color', 'w', 'Position', [50 50 1500 900]);
    tl = tiledlayout(fig, 4, 5, 'TileSpacing', 'compact', 'Padding', 'compact');
    for k = 1:numel(order)
        ax = nexttile(tl);
        i = find(S.Hemisphere == hemis(k) & S.Channel == order(k), 1);
        if isempty(i), axis(ax, 'off'); continue; end
        f = S.Frequency{i}; m = S.Magnitude{i};
        P = beta_peak_ratio(f, m, 'LowBand', opt.LowBand, 'HighBand', opt.HighBand);
        hold(ax, 'on');
        shade_bands(ax, opt.LowBand, opt.HighBand, max(m(f <= opt.XLim(2))) * 1.15);
        plot(ax, f, m, 'k-', 'LineWidth', 1.2);
        plot(ax, P.LowFreq, P.LowAmp, 'o', 'MarkerFaceColor', [0 0.45 0.70], 'MarkerEdgeColor', 'k');
        plot(ax, P.HighFreq, P.HighAmp, 'o', 'MarkerFaceColor', [0.84 0.37 0], 'MarkerEdgeColor', 'k');
        xlim(ax, opt.XLim);
        title(ax, sprintf('%s %s   R = %.2f', hemis(k), order(k), P.Ratio), 'FontWeight', 'normal');
        if mod(k - 1, 5) == 0, ylabel(ax, 'Magnitude (\muVp)'); end
        if k > 15, xlabel(ax, 'Frequency (Hz)'); end
    end
    if opt.Title == ""
        [~, name] = fileparts(json_file);
        opt.Title = name;
    end
    title(tl, opt.Title, 'Interpreter', 'none');
end

function shade_bands(ax, low, high, ymax)
    patch(ax, [low(1) low(2) low(2) low(1)], [0 0 ymax ymax], [0.83 0.92 0.97], 'EdgeColor', 'none');
    patch(ax, [high(1) high(2) high(2) high(1)], [0 0 ymax ymax], [0.98 0.88 0.77], 'EdgeColor', 'none');
    ylim(ax, [0 ymax]);
end
