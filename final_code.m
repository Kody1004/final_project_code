function fishing_game_spongebob_hardware_final
% SUSTAINABLE FISHING ADVENTURE - FINAL HARDWARE VERSION
% Pico #1 (game Pico):
%   LEFT / RIGHT / GREEN / WEIGHT:x.xx
%
% Pico #2 (motor Pico):
%   receives MOTOR_ON / MOTOR_OFF

clear; clc; close all;

%===================== SERIAL ==================
PICO_PORT  = "COM12";   % buttons + weight Pico
MOTOR_PORT = "COM14";   % motor Pico
BAUD_RATE = 115200;
DEBUG_SERIAL = false;

disp("Available ports:");
disp(serialportlist)

pico = serialport(PICO_PORT, BAUD_RATE);
configureTerminator(pico, "LF");
pause(2.5);
flush(pico);

motorPico = serialport(MOTOR_PORT, BAUD_RATE);
configureTerminator(motorPico, "LF");
pause(2.0);
flush(motorPico);

%% ===================== FILES =====================
BG_FILE                = "Spongebob_background.png";
AUDIO_BG_LOOP          = "spongebob.wav";
AUDIO_CORRECT          = "right.wav";
AUDIO_WRONG            = "wrongg.wav";
AUDIO_SPLASH           = "splash.wav";
AUDIO_SPONGE_CORRECT   = "correct_spongebob.wav";
AUDIO_SPONGE_WRONG     = "incorrect_spongebob.wav";
AUDIO_ENDING           = "ending.wav";

BG_MUSIC_VOLUME = 0.15;

%% ===================== TEXT LOOK =====================
MAIN_FONT = "Comic Sans MS";
ALT_FONT  = "Arial Rounded MT Bold";

%% ===================== GAME RULES =====================
TARGET_SCORE = 3;
MAX_TRIES    = 5;

SMALL_MIN_WT = 1.0;
SMALL_MAX_WT = 8.0;
BIG_MIN_WT   = 8.0;

LENGTH_MIN_OK = 1.8;
LENGTH_MAX_OK = 2.2;

%% ===================== TIMING =====================
START_SCREEN_TIME = 0.8;
QUESTION_TIME     = 0.35;
RESULT_TIME       = 1.0;
FISH_WAIT_TIME    = 0.7;
FISH_REVEAL_TIME  = 0.60;
FINAL_TIME        = 2.0;

%% ===================== STATE =====================
game.score = 0;
game.triesLeft = MAX_TRIES;
game.running = true;

questionBank = {
    struct('q',"What percent of global marine fish stocks are fished to the maximum limit or overfished?", ...
           'options',["20%","50%","70%","90%"], ...
           'correct',"90%"), ...
    struct('q',"In the past 40 years, about what percent decrease has there been in marine species?", ...
           'options',["0%","20%","40%","60%"], ...
           'correct',"40%"), ...
    struct('q',"What is one of the most highly caught fish?", ...
           'options',["Tuna","Salmon","Sardines","Pufferfish"], ...
           'correct',"Tuna"), ...
    struct('q',"Which of these fish is NOT in the Boston Harbor?", ...
           'options',["Bluefish","Clownfish","Striped Bass","Winter Flounder"], ...
           'correct',"Clownfish"), ...
    struct('q',"Which of the following is NOT an effect of overfishing?", ...
           'options',["Loss of biodiversity","Endangered species","Damage to coral reefs","Global warming","Decrease in algae growth"], ...
           'correct',"Global warming"), ...
    struct('q',"True or false: overfishing contributes to inequality between countries", ...
           'options',["True","False"], ...
           'correct',"True"), ...
    struct('q',"What is NOT a way to counteract overfishing?", ...
           'options',["Breed more fish","Temporary localized fishing bans","Expand marine protected areas","Control illegal fishing"], ...
           'correct',"Breed more fish"), ...
    struct('q',"What factors are measured when deciding if you can keep a fish you caught?", ...
           'options',["Color","Length and Weight","Shine"], ...
           'correct',"Length and Weight"), ...
    struct('q',"Which country overfishes the most?", ...
           'options',["United States","Russia","Japan","China"], ...
           'correct',"China")
};

questionOrder = randperm(numel(questionBank));

%% ===================== FIGURE =====================
fig = figure( ...
    'Name','Sustainable Fishing Adventure', ...
    'NumberTitle','off', ...
    'Color',[0.04 0.27 0.45], ...
    'MenuBar','none', ...
    'ToolBar','none', ...
    'HandleVisibility','callback', ...
    'CloseRequestFcn',@closeGame);

try
    set(fig,'WindowState','maximized');
catch
    try
        set(fig,'WindowStyle','normal');
        set(fig,'Units','normalized','Position',[0.03 0.06 0.94 0.86]);
    catch
    end
end

ax = axes('Parent',fig,'Position',[0 0 1 1]);
axis(ax,[0 1 0 1]);
axis(ax,'off');
hold(ax,'on');

%% ===================== BACKGROUND =====================
useImageBackground = false;
if isfile(BG_FILE)
    try
        bgImg = imread(BG_FILE);
        bg = image(ax,[0 1],[1 0],bgImg);
        useImageBackground = true;
    catch
        bg = image(ax,[0 1],[1 0],makeOceanFrame(0));
    end
else
    bg = image(ax,[0 1],[1 0],makeOceanFrame(0));
end
uistack(bg,'bottom');

%% ===================== SOUND =====================
bgPlayer = [];
bgData = [];
bgFs = [];
if isfile(AUDIO_BG_LOOP)
    try
        [bgData,bgFs] = audioread(AUDIO_BG_LOOP);
        bgData = BG_MUSIC_VOLUME * bgData;
        bgPlayer = audioplayer(bgData,bgFs);
        set(bgPlayer,'StopFcn',@restartBgMusic);
        play(bgPlayer);
    catch
        bgPlayer = [];
    end
end

%% ===================== UI OBJECTS =====================
overlay = rectangle(ax,'Position',[0 0 1 1], ...
    'FaceColor',[0 0 0], 'EdgeColor','none', 'Visible','off');

titlePanel = rectangle(ax,'Position',[0.14 0.73 0.72 0.16], ...
    'Curvature',[0.25 0.35], ...
    'FaceColor',[0.99 0.91 0.40], ...
    'EdgeColor',[1.00 0.97 0.75], ...
    'LineWidth',3.5, ...
    'Visible','off');

bottomPanel = rectangle(ax,'Position',[0.18 0.07 0.64 0.11], ...
    'Curvature',[0.06 0.10], ...
    'FaceColor',[0.03 0.14 0.24], ...
    'EdgeColor',[0.85 0.95 1.0], ...
    'LineWidth',2.2, ...
    'Visible','off');

optABox = rectangle(ax,'Position',[0.08 0.30 0.38 0.16], ...
    'Curvature',[0.08 0.08], ...
    'FaceColor',[0.09 0.49 0.64], ...
    'EdgeColor',[0.32 0.96 0.45], ...
    'LineWidth',3, 'Visible','off');

optBBox = rectangle(ax,'Position',[0.54 0.30 0.38 0.16], ...
    'Curvature',[0.08 0.08], ...
    'FaceColor',[0.09 0.49 0.64], ...
    'EdgeColor',[1.00 0.35 0.35], ...
    'LineWidth',3, 'Visible','off');

optCenterBox = rectangle(ax,'Position',[0.18 0.27 0.64 0.19], ...
    'Curvature',[0.08 0.08], ...
    'FaceColor',[0.09 0.49 0.64], ...
    'EdgeColor',[1.00 0.92 0.35], ...
    'LineWidth',4, 'Visible','off');

bigTitle = text(ax,0.5,0.81,'', ...
    'HorizontalAlignment','center', ...
    'FontName',ALT_FONT, ...
    'FontWeight','bold', ...
    'FontSize',28, ...
    'Color',[0.98 0.45 0.08], ...
    'Visible','off');

subTitle = text(ax,0.5,0.74,'', ...
    'HorizontalAlignment','center', ...
    'FontName',MAIN_FONT, ...
    'FontWeight','bold', ...
    'FontSize',17, ...
    'Color',[0.11 0.24 0.40], ...
    'Visible','off');

topLeft = text(ax,0.05,0.95,'', ...
    'HorizontalAlignment','left', ...
    'FontName',ALT_FONT, ...
    'FontWeight','bold', ...
    'FontSize',15, ...
    'Color','w', ...
    'Visible','off');

topRight = text(ax,0.95,0.95,'', ...
    'HorizontalAlignment','right', ...
    'FontName',ALT_FONT, ...
    'FontWeight','bold', ...
    'FontSize',15, ...
    'Color','w', ...
    'Visible','off');

mainText = text(ax,0.5,0.62,'', ...
    'HorizontalAlignment','center', ...
    'FontName',ALT_FONT, ...
    'FontWeight','bold', ...
    'FontSize',21, ...
    'Color','w', ...
    'Visible','on');

instructionText = text(ax,0.5,0.54,'', ...
    'HorizontalAlignment','center', ...
    'FontName',MAIN_FONT, ...
    'FontWeight','bold', ...
    'FontSize',14, ...
    'Color',[1.0 0.96 0.66], ...
    'Visible','off');

optAText = text(ax,0.27,0.38,'', ...
    'HorizontalAlignment','center', ...
    'FontName',MAIN_FONT, ...
    'FontWeight','bold', ...
    'FontSize',15, ...
    'Color','w', ...
    'Visible','off');

optBText = text(ax,0.73,0.38,'', ...
    'HorizontalAlignment','center', ...
    'FontName',MAIN_FONT, ...
    'FontWeight','bold', ...
    'FontSize',15, ...
    'Color','w', ...
    'Visible','off');

optCenterText = text(ax,0.50,0.37,'', ...
    'HorizontalAlignment','center', ...
    'FontName',MAIN_FONT, ...
    'FontWeight','bold', ...
    'FontSize',16, ...
    'Color','w', ...
    'Visible','off');

bottomText = text(ax,0.5,0.125,'', ...
    'HorizontalAlignment','center', ...
    'FontName',MAIN_FONT, ...
    'FontSize',13, ...
    'Color',[0.95 0.98 1], ...
    'Visible','off');

%% ===================== DECORATIVE FISH =====================
fish1 = patch(ax,[0.08 0.12 0.17 0.12],[0.55 0.59 0.55 0.51],[1.0 0.68 0.22], ...
    'EdgeColor','none','FaceAlpha',0.95);
fish1Tail = patch(ax,[0.06 0.08 0.08],[0.55 0.59 0.51],[1.0 0.80 0.32], ...
    'EdgeColor','none','FaceAlpha',0.95);
fish1Eye = plot(ax,0.136,0.565,'w.','MarkerSize',10);

fish2 = patch(ax,[0.82 0.86 0.91 0.86],[0.27 0.31 0.27 0.23],[0.98 0.45 0.58], ...
    'EdgeColor','none','FaceAlpha',0.95);
fish2Tail = patch(ax,[0.91 0.93 0.93],[0.27 0.31 0.23],[1.0 0.76 0.86], ...
    'EdgeColor','none','FaceAlpha',0.95);
fish2Eye = plot(ax,0.846,0.284,'w.','MarkerSize',9);

%% ===================== SIMPLE ANIMATED SPONGEBOB =====================
sbBody = rectangle(ax,'Position',[0.74 0.11 0.13 0.22], ...
    'Curvature',[0.05 0.05], ...
    'FaceColor',[0.98 0.90 0.20], ...
    'EdgeColor',[0.75 0.62 0.10], ...
    'LineWidth',2.5);
sbEyeL = rectangle(ax,'Position',[0.767 0.245 0.023 0.045], ...
    'Curvature',[1 1], 'FaceColor',[1 1 1], 'EdgeColor',[0 0 0], 'LineWidth',1.2);
sbEyeR = rectangle(ax,'Position',[0.804 0.245 0.023 0.045], ...
    'Curvature',[1 1], 'FaceColor',[1 1 1], 'EdgeColor',[0 0 0], 'LineWidth',1.2);
sbPupilL = rectangle(ax,'Position',[0.775 0.257 0.008 0.018], ...
    'Curvature',[1 1], 'FaceColor',[0.2 0.5 1], 'EdgeColor','none');
sbPupilR = rectangle(ax,'Position',[0.812 0.257 0.008 0.018], ...
    'Curvature',[1 1], 'FaceColor',[0.2 0.5 1], 'EdgeColor','none');
sbSmile = plot(ax,[0.775 0.792 0.809 0.826],[0.20 0.19 0.19 0.20], ...
    'Color',[0.5 0.15 0.15], 'LineWidth',2.0);
sbTie = patch(ax,[0.800 0.792 0.808],[0.162 0.138 0.138],[0.90 0.10 0.10], ...
    'EdgeColor','none');
sbLegL = plot(ax,[0.785 0.781],[0.11 0.065],'Color',[0.3 0.2 0.1],'LineWidth',2);
sbLegR = plot(ax,[0.825 0.829],[0.11 0.065],'Color',[0.3 0.2 0.1],'LineWidth',2);
sbArmL = plot(ax,[0.742 0.718],[0.22 0.20],'Color',[0.98 0.90 0.20],'LineWidth',4);
sbArmR = plot(ax,[0.870 0.895],[0.22 0.24],'Color',[0.98 0.90 0.20],'LineWidth',4);

%% ===================== START SCREEN =====================
resetUI();
if ~safeExists(), return; end

set(titlePanel,'Visible','on');
set(bigTitle,'String','SUSTAINABLE FISHING ADVENTURE','Visible','on');
set(subTitle,'String','Bikini Bottom needs your help!','Visible','on');
set(mainText,'String','Press GREEN to start');
set(instructionText,'String','LEFT / RIGHT to move, GREEN to choose','Visible','on');
set(bottomPanel,'Visible','on');
set(bottomText,'String','Waiting for Pico input...','Visible','on');

drainSerial(0.75);
animateScene(START_SCREEN_TIME,'start');
waitForGreenPress();
if ~safeExists() || ~game.running
    stopMusicAndClose();
    return;
end

%% ===================== MAIN LOOP =====================
for i = 1:numel(questionOrder)
    if ~safeExists() || ~game.running
        stopMusicAndClose();
        return;
    end
    if game.score >= TARGET_SCORE || game.triesLeft <= 0
        break;
    end

    q = questionBank{questionOrder(i)};
    questionTries = 0;

    % ---------------- QUESTION SCREEN ----------------
    resetUI();
    if ~safeExists(), stopMusicAndClose(); return; end

    set(topLeft,'String',sprintf('Question %d of %d', i, numel(questionOrder)),'Visible','on');
    set(topRight,'String',sprintf('Score: %d   |   Tries Left: %d', game.score, game.triesLeft),'Visible','on');
    set(mainText,'String',wrapText(char(q.q), 42),'FontSize',18);
    set(instructionText,'String','Use LEFT / RIGHT to scroll, GREEN to select','Visible','on');
    set(optCenterBox,'Visible','on');
    set(optCenterText,'Visible','on');
    set(bottomPanel,'Visible','on');
    set(bottomText,'String','Scroll through the answer choices.','Visible','on');
    playOneShot(AUDIO_SPLASH,0.6);
    drainSerial(0.10);
    animateScene(QUESTION_TIME,'question');

    selectedOption = getScrollableChoice(q.options);
    questionTries = questionTries + 1;

    if ~safeExists() || ~game.running
        stopMusicAndClose();
        return;
    end

    pulseCenterChoice(true);

    if strcmp(selectedOption, q.correct)
        % ---------------- CORRECT ANSWER ----------------
        resetUI();
        if ~safeExists(), stopMusicAndClose(); return; end

        set(overlay,'Visible','on','FaceColor',[0.10 0.45 0.12]);
        set(mainText,'String','Yay! That is correct!','FontSize',24);
        set(instructionText,'String','Get ready to fish!','Visible','on','Color',[1 1 0.8]);
        set(bottomPanel,'Visible','on');

        if questionTries == 1
            set(bottomText,'String','Correct on first try — motor starts!','Visible','on');
            sendMotorStart();
        else
            set(bottomText,'String','Correct, but motor stays off after a miss.','Visible','on');
            sendMotorStop();
        end

        playOneShot(AUDIO_CORRECT,1.0);
        bubbleBurst(12);
        pause(RESULT_TIME);
        if safeExists(), set(overlay,'Visible','off'); end

        % ---------------- START FISHING SCREEN ----------------
        resetUI();
        if ~safeExists(), stopMusicAndClose(); return; end

        set(topRight,'String',sprintf('Score: %d   |   Tries Left: %d', game.score, game.triesLeft),'Visible','on');
        set(mainText,'String','START FISHING!!!','FontSize',26);
        set(instructionText,'String','Waiting for a fish to be weighed...','Visible','on');
        set(bottomPanel,'Visible','on');

        if questionTries == 1
            set(bottomText,'String','The fish are swimming while the motor runs.','Visible','on');
        else
            set(bottomText,'String','The fish are swimming. Drop a fish on the scale.','Visible','on');
        end

        drainSerial(0.10);
        animateScene(FISH_WAIT_TIME,'fishing');

        [fishType, weightVal] = waitForFishDetection();
        sendMotorStop();
        motorIsRunning = false;

        while pico.NumBytesAvailable > 0 
            readline(pico);
        end 
        pause(0.15)

        if ~safeExists() || ~game.running
            stopMusicAndClose();
            return;
        end

        % ---------------- FISH DETECTED ----------------
        resetUI();
        if ~safeExists(), stopMusicAndClose(); return; end

        set(topRight,'String',sprintf('Score: %d   |   Tries Left: %d', game.score, game.triesLeft),'Visible','on');
        if strcmp(fishType,'BIG')
            set(mainText,'String','FISH DETECTED! BIG FISH','FontSize',22);
            weightRuleChoice = "Release";
        else
            set(mainText,'String','FISH DETECTED! SMALL FISH','FontSize',22);
            weightRuleChoice = "Keep";
        end
        set(instructionText,'String','Weight check complete!','Visible','on');
        set(bottomPanel,'Visible','on');
        set(bottomText,'String',sprintf('Weight detected: %.2f g', weightVal),'Visible','on');
        playOneShot(AUDIO_SPLASH,1.0);
        splashBurst(10);
        animateScene(FISH_REVEAL_TIME,'caught');

        % ---------------- LENGTH CHECK: > 1.8 ----------------
        resetUI();
        if ~safeExists(), stopMusicAndClose(); return; end

        set(topRight,'String',sprintf('Score: %d   |   Tries Left: %d', game.score, game.triesLeft),'Visible','on');
        set(mainText,'String','IS IT GREATER THAN 1.8?','FontSize',22);
        set(instructionText,'String','LEFT = No    RIGHT = Yes','Visible','on');
        set(bottomPanel,'Visible','on');
        set(bottomText,'String','Use LEFT / RIGHT, then GREEN to confirm.','Visible','on');

        gt18 = getYesNoSelection("No","Yes");
        if ~safeExists() || ~game.running
            stopMusicAndClose();
            return;
        end

        % ---------------- LENGTH CHECK: > 2.2 ----------------
        if strcmp(gt18,"Yes")
            resetUI();
            if ~safeExists(), stopMusicAndClose(); return; end

            set(topRight,'String',sprintf('Score: %d   |   Tries Left: %d', game.score, game.triesLeft),'Visible','on');
            set(mainText,'String','IS IT GREATER THAN 2.2?','FontSize',22);
            set(instructionText,'String','LEFT = No    RIGHT = Yes','Visible','on');
            set(bottomPanel,'Visible','on');
            set(bottomText,'String','Use LEFT / RIGHT, then GREEN to confirm.','Visible','on');

            gt22 = getYesNoSelection("No","Yes");
            if ~safeExists() || ~game.running
                stopMusicAndClose();
                return;
            end
        else
            gt22 = "No";
        end

        % ---------------- INTERPRET LENGTH ----------------
        if strcmp(gt18,"No")
            lengthCategory = "TOO_SHORT";
        elseif strcmp(gt22,"Yes")
            lengthCategory = "TOO_LONG";
        else
            lengthCategory = "IN_RANGE";
        end

        % ---------------- FINAL KEEP / RELEASE DECISION ----------------
        if strcmp(fishType,'BIG')
            correctChoice = "Release";
        elseif strcmp(lengthCategory,"TOO_SHORT")
            correctChoice = "Release";
        elseif strcmp(lengthCategory,"TOO_LONG")
            correctChoice = "Release";
        else
            correctChoice = "Keep";
        end

        resetUI();
        if ~safeExists(), stopMusicAndClose(); return; end

        set(topRight,'String',sprintf('Score: %d   |   Tries Left: %d', game.score, game.triesLeft),'Visible','on');
        set(mainText,'String','KEEP OR RELEASE?','FontSize',22);
        set(instructionText,'String','Use LEFT / RIGHT, then GREEN to choose','Visible','on');
        set(optABox,'Visible','on');
        set(optBBox,'Visible','on');
        set(optAText,'String','Keep','Visible','on');
        set(optBText,'String','Release','Visible','on');
        set(bottomPanel,'Visible','on');
        set(bottomText,'String',sprintf('Weight rule: %s   |   Length: %s', weightRuleChoice, lengthCategory),'Visible','on');

        fishDecision = getTwoChoiceSelection("Keep","Release");
        if ~safeExists() || ~game.running
            stopMusicAndClose();
            return;
        end

        if strcmp(fishDecision, correctChoice)
            game.score = game.score + 1;
            resetUI();
            if ~safeExists(), stopMusicAndClose(); return; end

            set(mainText,'String','Correct choice!','FontSize',24);
            set(instructionText,'String','Cute confetti! Your score goes up.','Visible','on');
            set(topRight,'String',sprintf('Score: %d   |   Tries Left: %d', game.score, game.triesLeft),'Visible','on');
            set(bottomPanel,'Visible','on');
            set(bottomText,'String','The game moves to the next question.','Visible','on');
            playAudioSequence({AUDIO_CORRECT, AUDIO_SPONGE_CORRECT}, [1.0, 1.0]);
            confettiBurst(24);
            pause(RESULT_TIME);
        else
            game.triesLeft = game.triesLeft - 1;
            resetUI();
            if ~safeExists(), stopMusicAndClose(); return; end

            set(overlay,'Visible','on','FaceColor',[0.50 0.10 0.10]);
            set(mainText,'String','Nooo! That was not the sustainable choice.','FontSize',20);
            set(instructionText,'String','Red overlay + tries decrease','Visible','on','Color',[1 0.90 0.90]);
            set(topRight,'String',sprintf('Score: %d   |   Tries Left: %d', game.score, game.triesLeft),'Visible','on');
            set(bottomPanel,'Visible','on');
            set(bottomText,'String','The game will move to the next question.','Visible','on');
            playAudioSequence({AUDIO_WRONG, AUDIO_SPONGE_WRONG}, [1.0, 1.0]);
            pause(RESULT_TIME);
            if safeExists(), set(overlay,'Visible','off'); end
        end
    else
        % ---------------- WRONG ANSWER ----------------
        sendMotorStop();
        game.triesLeft = game.triesLeft - 1;
        resetUI();
        if ~safeExists(), stopMusicAndClose(); return; end

        set(overlay,'Visible','on','FaceColor',[0.50 0.10 0.10]);
        set(mainText,'String','Oops! That was not right.','FontSize',24);
        set(instructionText,'String','The motor does not start after a wrong first try.','Visible','on','Color',[1 0.90 0.90]);
        set(bottomPanel,'Visible','on');
        set(bottomText,'String',sprintf('Tries left: %d', game.triesLeft),'Visible','on');
        playOneShot(AUDIO_WRONG,1.0);
        pause(RESULT_TIME);
        if safeExists(), set(overlay,'Visible','off'); end
    end
end

%% ===================== FINAL SCREEN =====================
sendMotorStop();

if ~safeExists() || ~game.running
    stopMusicAndClose();
    return;
end

resetUI();
if ~safeExists(), stopMusicAndClose(); return; end

set(titlePanel,'Visible','on');

if game.score >= TARGET_SCORE
    set(bigTitle,'String','YOU WIN!','Visible','on','Color',[0.10 0.70 0.25]);
    set(subTitle,'String','The ocean is smiling today.','Visible','on');
    set(mainText,'String',sprintf('Final Score: %d', game.score),'FontSize',24);
    set(bottomPanel,'Visible','on');
    set(bottomText,'String','You reached the target score!','Visible','on');
    playAudioSequence({AUDIO_CORRECT, AUDIO_SPONGE_CORRECT}, [1.0, 1.0]);
    confettiBurst(34);
else
    set(bigTitle,'String','GAME OVER','Visible','on','Color',[0.95 0.33 0.33]);
    set(subTitle,'String','But you still learned something important.','Visible','on');
    set(mainText,'String',sprintf('Final Score: %d   |   Tries Left: %d', game.score, game.triesLeft),'FontSize',20);
    set(bottomPanel,'Visible','on');
    set(bottomText,'String','You can always try again.','Visible','on');
    playOneShot(AUDIO_ENDING,1.0);
end

animateScene(FINAL_TIME,'final');

%% ===================== HELPERS =====================
    function tf = safeExists()
        tf = isgraphics(fig) && isgraphics(ax) && isgraphics(bg) && ...
             isgraphics(mainText) && isgraphics(bottomText) && ...
             isgraphics(optABox) && isgraphics(optBBox) && ...
             isgraphics(optCenterBox);
    end

    function closeGame(~,~)
        game.running = false;
        sendMotorStop();
        if isgraphics(fig)
            delete(fig);
        end
    end

    function stopMusicAndClose()
        try
            sendMotorStop();
        catch
        end
        try
            if ~isempty(bgPlayer)
                stop(bgPlayer);
            end
        catch
        end
        try
            clear pico motorPico
        catch
        end
        if isgraphics(fig)
            delete(fig);
        end
    end

    function restartBgMusic(~,~)
        try
            if game.running && ~isempty(bgData)
                bgPlayer = audioplayer(bgData,bgFs);
                set(bgPlayer,'StopFcn',@restartBgMusic);
                play(bgPlayer);
            end
        catch
        end
    end

    function playOneShot(filePath,vol)
        try
            if strlength(filePath) > 0 && isfile(filePath)
                [y,fs] = audioread(filePath);
                y = vol * y;
                sound(y,fs);
            end
        catch
        end
    end

    function playAudioSequence(fileList, volList)
        try
            yAll = [];
            fsTarget = [];

            for kk = 1:numel(fileList)
                thisFile = fileList{kk};
                thisVol = volList(kk);

                if isfile(thisFile)
                    [y,fs] = audioread(thisFile);

                    if isempty(fsTarget)
                        fsTarget = fs;
                    elseif fs ~= fsTarget
                        y = resample(y, fsTarget, fs);
                    end

                    y = thisVol * y;

                    if ~isempty(yAll)
                        if size(yAll,2) == 2 && size(y,2) == 1
                            y = [y y];
                        elseif size(yAll,2) == 1 && size(y,2) == 2
                            yAll = [yAll yAll];
                        end

                        gap = zeros(round(0.08*fsTarget), size(yAll,2));
                        yAll = [yAll; gap; y];
                    else
                        yAll = y;
                    end
                end
            end

            if ~isempty(yAll)
                sound(yAll, fsTarget);
            end
        catch
        end
    end

    function sendMotorStart()
        try
            writeline(motorPico,"MOTOR_ON");
        catch
        end
    end

    function sendMotorStop()
        try
            writeline(motorPico,"MOTOR_OFF");
        catch
        end
    end

    function logSerial(msg)
        if DEBUG_SERIAL
            disp("SERIAL -> " + msg);
        end
    end

    function msg = pollMessage()
        msg = "";
        if pico.NumBytesAvailable > 0
            msg = string(strtrim(readline(pico)));
            logSerial(msg);
        end
    end

    function drainSerial(durationSec)
        t0 = tic;
        while toc(t0) < durationSec
            if ~safeExists() || ~game.running
                return;
            end
            while pico.NumBytesAvailable > 0
                msg = string(strtrim(readline(pico)));
                logSerial(msg);
            end
            drawnow limitrate;
            pause(0.01);
        end
    end

    function waitForGreenPress()
        while true
            if ~safeExists() || ~game.running
                return;
            end

            msg = pollMessage();
            if strlength(msg) > 0
                if strcmp(msg,"GREEN")
                    if safeExists()
                        set(bottomText,'String','GREEN received. Starting...','Visible','on');
                    end
                    pause(0.2);
                    return;
                elseif startsWith(msg,"WEIGHT:")
                    w = str2double(extractAfter(msg,"WEIGHT:"));
                    if ~isnan(w) && safeExists()
                        set(bottomText,'String',sprintf('Waiting for GREEN... Current weight: %.2f g', w),'Visible','on');
                    end
                end
            end

            drawnow limitrate;
            pause(0.02);
        end
    end

    function selected = getScrollableChoice(options)
        idx = 1;
        showOption();

        while true
            if ~safeExists() || ~game.running
                selected = options(idx);
                return;
            end

            msg = pollMessage();
            if strlength(msg) > 0
                if strcmp(msg,"LEFT")
                    idx = idx - 1;
                    if idx < 1
                        idx = numel(options);
                    end
                    showOption();

                elseif strcmp(msg,"RIGHT")
                    idx = idx + 1;
                    if idx > numel(options)
                        idx = 1;
                    end
                    showOption();

                elseif strcmp(msg,"GREEN")
                    selected = options(idx);
                    return;
                end
            end

            drawnow limitrate;
            pause(0.02);
        end

        function showOption()
            if safeExists()
                set(optCenterText,'String',wrapText(char(options(idx)), 28),'Visible','on');
                set(bottomText,'String',sprintf('Option %d of %d', idx, numel(options)),'Visible','on');
            end
        end
    end

    function pulseCenterChoice(isCorrect)
        if ~safeExists(), return; end
        p0 = get(optCenterBox,'Position');
        if isCorrect
            set(optCenterBox,'FaceColor',[0.13 0.73 0.30]);
        else
            set(optCenterBox,'FaceColor',[0.89 0.32 0.32]);
        end
        for k = 1:8
            if ~safeExists(), return; end
            s = 1 + 0.02*sin(k*0.7);
            set(optCenterBox,'Position',scaleRect(p0,s));
            drawnow limitrate;
            pause(0.02);
        end
        if safeExists()
            set(optCenterBox,'Position',p0,'FaceColor',[0.09 0.49 0.64]);
        end
    end

    function selected = getTwoChoiceSelection(choiceA, choiceB)
        currentIdx = 1;
        if safeExists()
            set(optAText,'String',choiceA,'Visible','on');
            set(optBText,'String',choiceB,'Visible','on');
        end
        updateHighlight();

        while true
            if ~safeExists() || ~game.running
                if currentIdx == 1
                    selected = choiceA;
                else
                    selected = choiceB;
                end
                return;
            end

            msg = pollMessage();
            if strlength(msg) > 0
                if strcmp(msg,"LEFT")
                    currentIdx = 1;
                    updateHighlight();

                elseif strcmp(msg,"RIGHT")
                    currentIdx = 2;
                    updateHighlight();

                elseif strcmp(msg,"GREEN")
                    if currentIdx == 1
                        pulseChoice(optABox,true);
                        selected = choiceA;
                    else
                        pulseChoice(optBBox,true);
                        selected = choiceB;
                    end
                    return;
                end
            end

            drawnow limitrate;
            pause(0.02);
        end

        function updateHighlight()
            if ~safeExists(), return; end
            if currentIdx == 1
                set(optABox,'LineWidth',7,'EdgeColor',[1.00 0.97 0.35]);
                set(optBBox,'LineWidth',3,'EdgeColor',[1.00 0.35 0.35]);
            else
                set(optABox,'LineWidth',3,'EdgeColor',[0.32 0.96 0.45]);
                set(optBBox,'LineWidth',7,'EdgeColor',[1.00 0.97 0.35]);
            end
        end
    end

    function selected = getYesNoSelection(choiceA, choiceB)
        currentIdx = 1;

        if safeExists()
            set(optABox,'Visible','on');
            set(optBBox,'Visible','on');
            set(optAText,'String',choiceA,'Visible','on');
            set(optBText,'String',choiceB,'Visible','on');
        end
        updateHighlight();

        while true
            if ~safeExists() || ~game.running
                if currentIdx == 1
                    selected = choiceA;
                else
                    selected = choiceB;
                end
                return;
            end

            msg = pollMessage();
            if strlength(msg) > 0
                if strcmp(msg,"LEFT")
                    currentIdx = 1;
                    updateHighlight();

                elseif strcmp(msg,"RIGHT")
                    currentIdx = 2;
                    updateHighlight();

                elseif strcmp(msg,"GREEN")
                    if currentIdx == 1
                        pulseChoice(optABox,true);
                        selected = choiceA;
                    else
                        pulseChoice(optBBox,true);
                        selected = choiceB;
                    end
                    return;
                end
            end

            drawnow limitrate;
            pause(0.02);
        end

        function updateHighlight()
            if ~safeExists(), return; end
            if currentIdx == 1
                set(optABox,'LineWidth',7,'EdgeColor',[1.00 0.97 0.35]);
                set(optBBox,'LineWidth',3,'EdgeColor',[1.00 0.35 0.35]);
            else
                set(optABox,'LineWidth',3,'EdgeColor',[0.32 0.96 0.45]);
                set(optBBox,'LineWidth',7,'EdgeColor',[1.00 0.97 0.35]);
            end
        end
    end

    function [fishType, fishWeight] = waitForFishDetection()
    fishWeight = NaN;
    fishType = "SMALL";

    while true
        if ~safeExists() || ~game.running
            return;
        end

        msg = pollMessage();

        if strlength(msg) > 0 && startsWith(msg,"WEIGHT:")
            w = str2double(extractAfter(msg,"WEIGHT:"));

            if ~isnan(w) && safeExists()
                set(bottomText,'String',sprintf('Current weight: %.2f g', w),'Visible','on');
                drawnow limitrate;

                % ignore empty cup / negative / tiny noise
                if w > BIG_MIN_WT
                    fishWeight = w;
                    fishType = "BIG";
                    return;

                elseif w >= SMALL_MIN_WT && w <= SMALL_MAX_WT
                    fishWeight = w;
                    fishType = "SMALL";
                    return;
                end
            end
        end

        pause(0.02);
    end
end
    function resetUI()
        if ~safeExists(), return; end
        set(titlePanel,'Visible','off');
        set(bottomPanel,'Visible','off');
        set(optABox,'Visible','off','FaceColor',[0.09 0.49 0.64], ...
            'Position',[0.08 0.30 0.38 0.16],'LineWidth',3,'EdgeColor',[0.32 0.96 0.45]);
        set(optBBox,'Visible','off','FaceColor',[0.09 0.49 0.64], ...
            'Position',[0.54 0.30 0.38 0.16],'LineWidth',3,'EdgeColor',[1.00 0.35 0.35]);
        set(optCenterBox,'Visible','off','FaceColor',[0.09 0.49 0.64], ...
            'Position',[0.18 0.27 0.64 0.19],'LineWidth',4,'EdgeColor',[1.00 0.92 0.35]);
        set(overlay,'Visible','off');
        set(bigTitle,'String','','Visible','off','Color',[0.98 0.45 0.08],'FontSize',28,'Rotation',0);
        set(subTitle,'String','','Visible','off','Color',[0.11 0.24 0.40],'FontSize',17,'Rotation',0);
        set(topLeft,'String','','Visible','off');
        set(topRight,'String','','Visible','off');
        set(mainText,'String','','Visible','on','Color','w','FontSize',21,'Position',[0.5 0.62 0]);
        set(instructionText,'String','','Visible','off','Color',[1.0 0.96 0.66]);
        set(optAText,'String','','Visible','off');
        set(optBText,'String','','Visible','off');
        set(optCenterText,'String','','Visible','off');
        set(bottomText,'String','','Visible','off');
    end

    function animateScene(duration,modeTag)
        t0 = tic;
        while toc(t0) < duration
            if ~safeExists() || ~game.running
                return;
            end
            t = toc(t0);

            if ~useImageBackground && isgraphics(bg)
                set(bg,'CData',makeOceanFrame(t));
            end

            moveFish(t);
            animateSpongeBob(t,modeTag);

            if safeExists() && strcmp(get(bigTitle,'Visible'),'on')
                set(bigTitle,'Rotation',1.2*sin(3*t));
            end
            if safeExists() && strcmp(get(mainText,'Visible'),'on')
                pos = get(mainText,'Position');
                pos(2) = 0.62 + 0.010*sin(4*t);
                set(mainText,'Position',pos);
            end

            drawnow limitrate;
            pause(0.02);
        end
    end

    function moveFish(t)
        if ~safeExists(), return; end
        dx1 = mod(t*0.18,1.20) - 0.20;
        dy1 = 0.012*sin(6*t);
        set(fish1,'XData',[0.08 0.12 0.17 0.12]+dx1,'YData',[0.55 0.59 0.55 0.51]+dy1);
        set(fish1Tail,'XData',[0.06 0.08 0.08]+dx1,'YData',[0.55 0.59 0.51]+dy1);
        set(fish1Eye,'XData',0.136+dx1,'YData',0.565+dy1);

        dx2 = 1.15 - mod(t*0.14,1.25);
        dy2 = 0.010*sin(5*t+1.2);
        set(fish2,'XData',[0.82 0.86 0.91 0.86]-dx2,'YData',[0.27 0.31 0.27 0.23]+dy2);
        set(fish2Tail,'XData',[0.91 0.93 0.93]-dx2,'YData',[0.27 0.31 0.23]+dy2);
        set(fish2Eye,'XData',0.846-dx2,'YData',0.284+dy2);
    end

    function animateSpongeBob(t,modeTag)
        if ~safeExists(), return; end
        bob = 0.006*sin(5*t);
        armSwing = 0.018*sin(5*t);
        eyeShift = 0.002*sin(6*t);

        set(sbBody,'Position',[0.74 0.11+bob 0.13 0.22]);
        set(sbEyeL,'Position',[0.767 0.245+bob 0.023 0.045]);
        set(sbEyeR,'Position',[0.804 0.245+bob 0.023 0.045]);
        set(sbPupilL,'Position',[0.775+eyeShift 0.257+bob 0.008 0.018]);
        set(sbPupilR,'Position',[0.812+eyeShift 0.257+bob 0.008 0.018]);
        set(sbSmile,'XData',[0.775 0.792 0.809 0.826],'YData',[0.20 0.19 0.19 0.20]+bob);
        set(sbTie,'XData',[0.800 0.792 0.808],'YData',[0.162 0.138 0.138]+bob);
        set(sbLegL,'XData',[0.785 0.781],'YData',[0.11 0.065]+bob);
        set(sbLegR,'XData',[0.825 0.829],'YData',[0.11 0.065]+bob);

        switch char(modeTag)
            case {'caught','final','fishing'}
                set(sbArmL,'XData',[0.742 0.715],'YData',[0.22 0.24]+bob);
                set(sbArmR,'XData',[0.870 0.898],'YData',[0.22 0.27]+bob);
            case 'question'
                set(sbArmL,'XData',[0.742 0.718],'YData',[0.22 0.20+armSwing]+bob);
                set(sbArmR,'XData',[0.870 0.895],'YData',[0.22 0.24-armSwing]+bob);
            otherwise
                set(sbArmL,'XData',[0.742 0.718],'YData',[0.22 0.20]+bob);
                set(sbArmR,'XData',[0.870 0.895],'YData',[0.22 0.24]+bob);
        end
    end

    function pulseChoice(rectObj,isCorrect)
        if ~safeExists(), return; end
        p0 = get(rectObj,'Position');
        if isCorrect
            set(rectObj,'FaceColor',[0.13 0.73 0.30]);
        else
            set(rectObj,'FaceColor',[0.89 0.32 0.32]);
        end
        for k = 1:8
            if ~safeExists(), return; end
            s = 1 + 0.02*sin(k*0.7);
            set(rectObj,'Position',scaleRect(p0,s));
            drawnow limitrate;
            pause(0.02);
        end
        if safeExists()
            set(rectObj,'Position',p0,'FaceColor',[0.09 0.49 0.64]);
        end
    end

    function r = scaleRect(rectIn,s)
        cx = rectIn(1) + rectIn(3)/2;
        cy = rectIn(2) + rectIn(4)/2;
        w = rectIn(3)*s;
        h = rectIn(4)*s;
        r = [cx-w/2, cy-h/2, w, h];
    end

    function confettiBurst(n)
        if ~safeExists(), return; end
        hs = gobjects(1,n);
        cols = [1 0.5 0.2; 1 0.9 0.2; 0.3 0.85 0.4; 0.35 0.75 1; 1 0.45 0.7];
        for j = 1:n
            x = 0.25 + 0.50*rand();
            y = 0.55 + 0.22*rand();
            c = cols(mod(j-1,size(cols,1))+1,:);
            hs(j) = rectangle(ax,'Position',[x y 0.012 0.018], ...
                'Curvature',[0.2 0.2],'FaceColor',c,'EdgeColor','none');
        end
        for k = 1:18
            for j = 1:n
                if isgraphics(hs(j))
                    pos = hs(j).Position;
                    pos(1) = pos(1) + 0.003*cos(j+k);
                    pos(2) = pos(2) - 0.011 - 0.0005*j;
                    hs(j).Position = pos;
                end
            end
            drawnow limitrate;
            pause(0.02);
        end
        delete(hs(isgraphics(hs)));
    end

    function bubbleBurst(n)
        if ~safeExists(), return; end
        hs = gobjects(1,n);
        xs = 0.50 + 0.06*randn(1,n);
        ys = 0.56 + 0.04*randn(1,n);
        for j = 1:n
            hs(j) = rectangle(ax,'Position',[xs(j) ys(j) 0.012 0.012], ...
                'Curvature',[1 1],'EdgeColor',[0.90 0.97 1.0], ...
                'LineWidth',1.2,'FaceColor','none');
        end
        for k = 1:10
            for j = 1:n
                if isgraphics(hs(j))
                    pos = hs(j).Position;
                    pos(1) = pos(1) + 0.002*cos(j+k);
                    pos(2) = pos(2) + 0.007 + 0.0005*j;
                    pos(3) = pos(3)*1.02;
                    pos(4) = pos(4)*1.02;
                    hs(j).Position = pos;
                end
            end
            drawnow limitrate;
            pause(0.018);
        end
        delete(hs(isgraphics(hs)));
    end

    function splashBurst(n)
        if ~safeExists(), return; end
        hs = gobjects(1,n);
        for j = 1:n
            ang = 2*pi*j/n;
            x = 0.50 + 0.03*cos(ang);
            y = 0.50 + 0.03*sin(ang);
            hs(j) = plot(ax,x,y,'.','Color',[0.88 0.97 1],'MarkerSize',18);
        end
        for k = 1:10
            for j = 1:n
                if isgraphics(hs(j))
                    set(hs(j),'XData',hs(j).XData + 0.008*cos(j+k), ...
                              'YData',hs(j).YData + 0.010*sin(j+k));
                end
            end
            drawnow limitrate;
            pause(0.018);
        end
        delete(hs(isgraphics(hs)));
    end

    function frame = makeOceanFrame(t)
        n = 320;
        m = 600;
        [X,Y] = meshgrid(linspace(0,1,m), linspace(0,1,n));
        R = 0.05 + 0.03*sin(2*pi*(Y*0.8 + t*0.15));
        G = 0.38 + 0.24*(1-Y) + 0.02*sin(2*pi*(X*1.1 + t*0.2));
        B = 0.62 + 0.25*(1-Y);
        waves = 0.03*sin(2*pi*(4*X + t*0.5)).*exp(-2*Y);
        R = R + waves;
        G = G + 0.5*waves;
        sandMask = Y > 0.82;
        R = R + sandMask.*0.35;
        G = G + sandMask.*0.28;
        B = B + sandMask.*0.08;
        frame = cat(3,clamp01(R),clamp01(G),clamp01(B));
    end

    function out = clamp01(x)
        out = max(0,min(1,x));
    end

    function out = wrapText(txt, maxChars)
        words = split(string(txt));
        line = "";
        lines = strings(0);
        for ii = 1:numel(words)
            testLine = strtrim(line + " " + words(ii));
            if strlength(testLine) > maxChars
                lines(end+1) = strtrim(line); %#ok<AGROW>
                line = words(ii);
            else
                line = testLine;
            end
        end
        lines(end+1) = strtrim(line);
        out = char(strjoin(lines, newline));
    end
end
