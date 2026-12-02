function S = read_survey_spectra(json_file)
%READ_SURVEY_SPECTRA  Monopolar spectra of a Medtronic Percept PC BrainSense Survey.
%
%   S = READ_SURVEY_SPECTRA(json_file) reads a Percept PC session report
%   (JSON export) and returns a table with one row per monopolar recording
%   (10 per lead):
%
%       Hemisphere   "Left" or "Right"
%       Channel      Medtronic contact name: "0", "1A", "1B", "1C", "2A",
%                    "2B", "2C", "3" (left lead) or "8", "9A" ... "11"
%                    (right lead); "L1" / "L2" = average of the three
%                    segments of level 1 / level 2
%       Contact      contact number 0-15 (left lead 0-7, right lead 8-15);
%                    NaN for L1 and L2
%       Frequency    frequency bins (Hz), 1 x N
%       Magnitude    magnitude spectrum computed by the device (uVp), 1 x N
%       Artifact     true if the device flagged a signal-quality artifact
%
%   The monopolar spectra are stored in BrainSenseSurveys(..).ElectrodeIdentifier.
%
%   See also BETA_PEAK_RATIO, PLOT_SPECTRA, PLOT_SPECTRA_COMPARE.

    d = jsondecode(fileread(json_file));
    if ~isfield(d, 'BrainSenseSurveys')
        error('read_survey_spectra:noSurvey', '%s contains no BrainSense Survey.', json_file);
    end

    entries = {};
    blocks = as_cell(d.BrainSenseSurveys);
    for b = 1:numel(blocks)
        if isfield(blocks{b}, 'ElectrodeIdentifier')
            entries = as_cell(blocks{b}.ElectrodeIdentifier);
            break;
        end
    end
    if isempty(entries)
        error('read_survey_spectra:noMonopolar', '%s contains no monopolar survey.', json_file);
    end

    electrodes = ["ZERO_RING" "ONE_A" "ONE_B" "ONE_C" "TWO_A" "TWO_B" "TWO_C" "THREE_RING"];
    namesLeft  = ["0" "1A" "1B" "1C" "2A" "2B" "2C" "3"];
    namesRight = ["8" "9A" "9B" "9C" "10A" "10B" "10C" "11"];

    n = numel(entries);
    Hemisphere = strings(n, 1); Channel = strings(n, 1); Contact = nan(n, 1);
    Frequency = cell(n, 1); Magnitude = cell(n, 1); Artifact = false(n, 1);
    for i = 1:n
        e = entries{i};
        Hemisphere(i) = after_dot(e.Hemisphere);
        elec = erase(after_dot(e.SensingElectrodes), "ELECTRODE_");
        k = find(electrodes == elec, 1);
        if ~isempty(k)
            isRight = Hemisphere(i) == "Right";
            Contact(i) = k - 1 + 8 * isRight;
            if isRight, Channel(i) = namesRight(k); else, Channel(i) = namesLeft(k); end
        elseif elec == "ONE_RING"
            Channel(i) = "L1";
        elseif elec == "TWO_RING"
            Channel(i) = "L2";
        else
            Channel(i) = elec;
        end
        Frequency{i} = double(e.LFPFrequencyinHertz(:))';
        Magnitude{i} = double(e.LFPMagnitudeinMicroVoltPeak(:))';
        Artifact(i) = isfield(e, 'ArtifactStatus') && contains(string(e.ArtifactStatus), "ARTIFACT_PRESENT");
    end
    S = table(Hemisphere, Channel, Contact, Frequency, Magnitude, Artifact);
end

function c = as_cell(x)
% jsondecode returns a struct array or a cell array depending on the file.
    if iscell(x), c = x(:); else, c = num2cell(x(:)); end
end

function s = after_dot(x)
% "HemisphereLocationDef.Left" -> "Left"; "Left" -> "Left"
    s = string(x);
    k = strfind(s, '.');
    if ~isempty(k), s = extractAfter(s, k(end)); end
end
