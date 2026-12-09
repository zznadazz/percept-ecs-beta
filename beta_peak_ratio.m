function P = beta_peak_ratio(freq, mag, varargin)
%BETA_PEAK_RATIO  Low- and high-beta peak amplitudes of a spectrum and their ratio.
%
%   P = BETA_PEAK_RATIO(freq, mag) finds the local maxima of the spectrum
%   over the whole frequency range (FINDPEAKS, 0 Hz excluded) and, in each
%   band, takes the largest local maximum inside the band (limits included).
%   Detecting the maxima on the whole spectrum, rather than on each band
%   alone, avoids missing peaks close to a band limit. If a band contains no
%   local maximum, the in-band sample closest to the band's median magnitude
%   is used instead and the peak is flagged (same rule for every spectrum).
%   (The band maximum would then lie on the flank of the neighbouring peak.)
%
%       R = P_low / P_high                                        (Eq. 1)
%
%   P = BETA_PEAK_RATIO(..., Name, Value) options:
%       'LowBand'   low-beta band (Hz), default [10 20]
%       'HighBand'  high-beta band (Hz), default [20 30]
%
%   Returns a struct:
%       LowFreq, LowAmp     low-beta peak frequency (Hz) and amplitude
%       LowIsLocalMax       false if no local maximum in the band (median
%                           sample used instead)
%       HighFreq, HighAmp, HighIsLocalMax   same for high beta
%       Ratio               LowAmp / HighAmp
%
%   Requires the Signal Processing Toolbox (FINDPEAKS).
%
%   Example
%       S = read_survey_spectra('recording.json');
%       P = beta_peak_ratio(S.Frequency{1}, S.Magnitude{1});
%
%   See also READ_SURVEY_SPECTRA, FINDPEAKS.

    p = inputParser;
    addParameter(p, 'LowBand', [10 20]);
    addParameter(p, 'HighBand', [20 30]);
    parse(p, varargin{:});
    opt = p.Results;

    freq = double(freq(:))';
    mag  = double(mag(:))';
    keep = freq > 0;
    [pks, locs] = findpeaks(mag(keep), freq(keep));

    [P.LowFreq, P.LowAmp, P.LowIsLocalMax] = band_peak(freq, mag, opt.LowBand, pks, locs);
    [P.HighFreq, P.HighAmp, P.HighIsLocalMax] = band_peak(freq, mag, opt.HighBand, pks, locs);
    P.Ratio = P.LowAmp / P.HighAmp;
end

function [pf, pm, isLocalMax] = band_peak(freq, mag, band, pks, locs)
% Largest local maximum inside BAND; if there is none, the in-band sample
% closest to the band's median magnitude.
    inBand = locs >= band(1) & locs <= band(2);
    if any(inBand)
        bp = pks(inBand); bl = locs(inBand);
        [pm, i] = max(bp);
        pf = bl(i);
        isLocalMax = true;
    else
        sel = freq >= band(1) & freq <= band(2);
        fb = freq(sel); mb = mag(sel);
        [~, i] = min(abs(mb - median(mb)));
        pm = mb(i); pf = fb(i);
        isLocalMax = false;
    end
end
