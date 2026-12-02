function R = stimulation_bouts(json_file, varargin)
%STIMULATION_BOUTS  Stimulation delivered under patient-controlled switching,
%   reconstructed from the event log of a Medtronic Percept PC.
%
%   The device logs when stimulation is switched on and off (by the patient
%   or the clinician) but not the cycling within a switch-on. Each switch-on
%   starts with an ON phase, so a switch-on lasting D minutes is divided
%   into K = ceil(D / (ON + OFF)) bouts starting every ON + OFF minutes, the
%   k-th bout spanning [k(ON+OFF), min(k(ON+OFF) + ON, D)] minutes after the
%   switch-on, k = 0 ... K-1 (ON = 120 min and OFF = 40 min by default).
%
%   R = STIMULATION_BOUTS(json_file) reads the event log
%   (DiagnosticData.EventLogs) of a Percept PC session report (JSON) and returns:
%       R.switchOns  Start, End, DurationMin, Open
%       R.bouts      Start, End, DurationMin, SwitchOn (row of R.switchOns), Open
%       R.daily      Date, LoggedHours, FullDay, NSwitchOns, NBouts
%       R.monthly    Month, NFullDays, BoutsPerDayMean, BoutsPerDaySD,
%                    NBouts, BoutMinMean, BoutMinSD, BoutMinMedian
%   A switch-on still running when the log was read (Open = true) has an
%   unknown end and is left out of the counts and durations. Bouts and
%   switch-ons are assigned to the day and month in which they start;
%   bouts per day are summarized over full days only (>= 23 h logged, to
%   allow for daylight-saving days).
%
%   R = STIMULATION_BOUTS(..., Name, Value) options:
%       'Since'        keep events from this date on, e.g. '2026-02-09'
%                      (default: whole log)
%       'CycleOn'      ON phase of the programmed cycling (min), default 120
%       'CycleOff'     OFF phase (min), default 40
%       'MinSwitchOn'  switch-ons shorter than this (s) are ignored, default 60
%       'TimeZone'     time zone for days and months, default 'Europe/Paris'
%
%   Example
%       R = stimulation_bouts('session_report.json', 'Since', '2026-02-09');
%       disp(R.monthly)
%
%   See also READ_SURVEY_SPECTRA.

    p = inputParser;
    addParameter(p, 'Since', '');
    addParameter(p, 'CycleOn', 120);
    addParameter(p, 'CycleOff', 40);
    addParameter(p, 'MinSwitchOn', 60);
    addParameter(p, 'TimeZone', 'Europe/Paris');
    parse(p, varargin{:});
    opt = p.Results;
    TZ = opt.TimeZone;
    cyc = opt.CycleOn + opt.CycleOff;

    % ---- switch-on / switch-off events
    d = jsondecode(fileread(json_file));
    logEnd = utc_time(d.SessionEndDate, TZ);
    ev = as_cell(d.DiagnosticData.EventLogs);
    t = NaT(0, 1, 'TimeZone', TZ); state = strings(0, 1);
    for i = 1:numel(ev)
        if isfield(ev{i}, 'TherapyStatus')
            t(end+1, 1) = utc_time(ev{i}.DateTime, TZ);            %#ok<AGROW>
            state(end+1, 1) = after_dot(ev{i}.TherapyStatus);       %#ok<AGROW> "ON" / "OFF"
        end
    end
    [t, order] = sort(t); state = state(order);
    if ~isempty(opt.Since)
        keep = t >= datetime(opt.Since, 'InputFormat', 'yyyy-MM-dd', 'TimeZone', TZ);
        t = t(keep); state = state(keep);
    end
    if isempty(t)
        error('stimulation_bouts:noEvents', 'No switch-on/off event in %s.', json_file);
    end

    % ---- switch-ons: from an ON event to the next event (or end of the log)
    tNext = [t(2:end); logEnd];
    isOpen = false(numel(t), 1); isOpen(end) = true;
    dur = minutes(tNext - t);
    on = state == "ON" & dur * 60 >= opt.MinSwitchOn;
    sw = table(t(on), tNext(on), dur(on), isOpen(on), ...
        'VariableNames', {'Start', 'End', 'DurationMin', 'Open'});

    % ---- stimulation bouts
    bStart = NaT(0, 1, 'TimeZone', TZ); bDur = zeros(0, 1); bSw = zeros(0, 1); bOpen = false(0, 1);
    for i = 1:height(sw)
        D = sw.DurationMin(i);
        k = 0;
        while k * cyc < D
            bStart(end+1, 1) = sw.Start(i) + minutes(k * cyc);   %#ok<AGROW>
            bDur(end+1, 1) = min(opt.CycleOn, D - k * cyc);       %#ok<AGROW>
            bSw(end+1, 1) = i;                                     %#ok<AGROW>
            bOpen(end+1, 1) = sw.Open(i);                          %#ok<AGROW>
            k = k + 1;
        end
    end
    bouts = table(bStart, bStart + minutes(bDur), bDur, bSw, bOpen, ...
        'VariableNames', {'Start', 'End', 'DurationMin', 'SwitchOn', 'Open'});

    % ---- per day
    logStart = t(1);
    dayStart = (dateshift(logStart, 'start', 'day'):caldays(1):dateshift(logEnd, 'start', 'day'))';
    dayEnd = dayStart + caldays(1);
    Date = string(datetime(dayStart, 'Format', 'yyyy-MM-dd'));
    LoggedHours = hours(min(dayEnd, logEnd) - max(dayStart, logStart));
    FullDay = LoggedHours >= 23;
    bDay = string(datetime(bouts.Start, 'Format', 'yyyy-MM-dd'));
    sDay = string(datetime(sw.Start, 'Format', 'yyyy-MM-dd'));
    NBouts = arrayfun(@(x) sum(bDay == x & ~bouts.Open), Date);
    NSwitchOns = arrayfun(@(x) sum(sDay == x & ~sw.Open), Date);
    daily = table(Date, LoggedHours, FullDay, NSwitchOns, NBouts);

    % ---- per month
    dMonth = extractBefore(Date, 8);
    bMonth = extractBefore(bDay, 8);
    Month = unique(dMonth, 'stable');
    nM = numel(Month);
    [NFullDays, BoutsPerDayMean, BoutsPerDaySD, NBoutsM, BoutMinMean, BoutMinSD, BoutMinMedian] = deal(nan(nM, 1));
    for k = 1:nM
        c = daily.NBouts(daily.FullDay & dMonth == Month(k));
        a = bouts.DurationMin(bMonth == Month(k) & ~bouts.Open);
        NFullDays(k) = numel(c);
        BoutsPerDayMean(k) = mean(c); BoutsPerDaySD(k) = std(c);
        NBoutsM(k) = numel(a);
        BoutMinMean(k) = mean(a); BoutMinSD(k) = std(a); BoutMinMedian(k) = median(a);
    end
    monthly = table(Month, NFullDays, BoutsPerDayMean, BoutsPerDaySD, NBoutsM, ...
        BoutMinMean, BoutMinSD, BoutMinMedian, 'VariableNames', {'Month', 'NFullDays', ...
        'BoutsPerDayMean', 'BoutsPerDaySD', 'NBouts', 'BoutMinMean', 'BoutMinSD', 'BoutMinMedian'});

    R = struct('switchOns', sw, 'bouts', bouts, 'daily', daily, 'monthly', monthly, ...
        'params', opt);
end

function t = utc_time(s, TZ)
    t = datetime(s, 'InputFormat', 'yyyy-MM-dd''T''HH:mm:ss''Z''', 'TimeZone', 'UTC');
    t.TimeZone = TZ;
end

function c = as_cell(x)
    if iscell(x), c = x(:); elseif isempty(x), c = {}; else, c = num2cell(x(:)); end
end

function s = after_dot(x)
    s = string(x);
    k = strfind(s, '.');
    if ~isempty(k), s = extractAfter(s, k(end)); end
end
