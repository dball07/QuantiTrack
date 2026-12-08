function varargout = QuantiTrack(varargin)
% QUANTITRACK M-file for quantitrack.fig
%      QUANTITRACK, by itself, creates a new QUANTITRACK or raises the existing
%      singleton*.
%
%      H = QUANTITRACK returns the handle to a new QUANTITRACK or the handle to
%      the existing singleton*.
%
%      QUANTITRACK('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in QUANTITRACK.M with the given input arguments.
%
%      QUANTITRACK('Property','Value',...) creates a new QUANTITRACK or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before quantitrack_openingfcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to quantitrack_openingfcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help quantitrack

% Last Modified by GUIDE v2.5 01-May-2025 12:47:13

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
    'gui_Singleton',  gui_Singleton, ...
    'gui_OpeningFcn', @TrackGui_OpeningFcn, ...
    'gui_OutputFcn',  @TrackGui_OutputFcn, ...
    'gui_LayoutFcn',  [] , ...
    'gui_Callback',   []);
if nargin && ischar(varargin{1})
    gui_State.gui_Callback = str2func(varargin{1});
end

if nargout
    [varargout{1:nargout}] = gui_mainfcn(gui_State, varargin{:});
else
    gui_mainfcn(gui_State, varargin{:});
end
% End initialization code - DO NOT EDIT


% --- Executes just before quantitrack is made visible.
function TrackGui_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to quantitrack (see VARARGIN)

%set up the menu bar
handles = QT_menuSetup(handles);
% Choose default command line output for quantitrack

handles.output = hObject;

%Check if parallel computing toolbox is available
gui_version_str = 'v2026.11.25';
VER = ver;


for i = 1:length(VER)
    parCompToolExist = strcmp('Parallel Computing Toolbox',VER(i).Name);
    if parCompToolExist
        break
    end
end
if parCompToolExist
    %if the parallel toolbox is detected, check if it is available. THis is
    %necessary if using a concurrent MATLAB license
    par_status = license('test','distrib_computing_toolbox');
    if par_status == 0
        parCompToolExist = 0;
    end
end


if parCompToolExist
    parUseQuest = questdlg('Do you want to use Parallel Computing?','Parallel Processing','Yes','No','Yes');
    switch parUseQuest
        case 'Yes'
            handles.useParallel = 1;
            parpool;
            set(handles.ParallelUseSelect,'Text','Use Serial Computing');
        case 'No'
            handles.useParallel = 0;
            set(handles.ParallelUseSelect,'Text','Use Parallel Computing');
    end
else
    handles.useParallel = 0;
    set(handles.ParallelUseSelect,'Enable','off');

end
% Get Defaults for Acquisition and analysis parameters.
%check if there is a local_default file
QT_location = getQuantiTrackLoc();
LocDefaultExists = dir(fullfile(QT_location,'QuantiTrack_localDefaults.mat'));

%if we don't have the local version, then we will create it and save
if isempty(LocDefaultExists)
    %Load in the master default parameters
    Profiles_in = load('QuantiTrack_defaults.mat');
    lastProfile = 1; %to specify which profile was last used
    %ask the user for the location to store all tracking files
    title_str = ['Select the Location where all Tracking ' ...
        'files will be saved'];
    if ~ispc; menu(title_str,'OK'); end
    trackingSaveDir = uigetdir(pwd,['Select the Location where all Tracking ' ...
        'files will be saved']);
    Profiles = Profiles_in.Profiles;
    Profiles(1).trackingSaveDir = trackingSaveDir;
    
    save(fullfile(QT_location,'QuantiTrack_localDefaults.mat'), 'Profiles', 'lastProfile');
    
else
    IN = load(fullfile(QT_location,'QuantiTrack_localDefaults.mat'));
    if ~isfield(IN,'Profiles')
        %This part should generally not be needed, only including for initial
        %testing where versions without Profiles were installed
        %Load in the master default parameters
        Profiles_in = load('QuantiTrack_defaults.mat');
        lastProfile = 1; %to specify which profile was last used
        %Here we will use the previously saved database location
        Profiles = Profiles_in.Profiles;
        Profiles(1).trackingSaveDir = IN.trackingSaveDir;

        save(fullfile(QT_location,'QuantiTrack_localDefaults.mat'), 'Profiles', 'lastProfile');
    else
        Profiles = IN.Profiles;
        lastProfile = IN.lastProfile;

    end
    % handles.Defaults = load(fullfile(QT_location,'QuantiTrack_localDefaults.mat'),'ShortestTrack', ...
    %     'exposureTime','frameTime','pixelSize','JHistBinSize','JHistMaxFrameN','MSD_fit_Threshold',...
    %     'ThreshL','ThreshH','minBoundFrames','objNA','lambda','lastName',...
    %     'lastSession','lastCondition','lastCellProtein','trackingSaveDir');

    %Make sure we still have access to the tracking file database location
    
    curD = pwd;
    try cd(Profiles(lastProfile).trackingSaveDir)
    catch ME
        if (strcmp(ME.identifier,'MATLAB:cd:NonExistentFolder')) || (strcmp(ME.message,'Path must be a text scalar.'))
            title_str = ['Select the Location where all Tracking ' ...
            'files will be saved'];
            if ~ispc; menu(title_str,'OK'); end
            trackingSaveDir = uigetdir(pwd,title_str);
            Profiles(lastProfile).trackingSaveDir = trackingSaveDir;
            

            save(fullfile(QT_location,'QuantiTrack_localDefaults.mat'), 'Profiles','lastProfile');
        end

    end
    cd(curD);
    


end
%Store the profiles in case we need them
handles.Profiles = Profiles;
handles.curProfileID = lastProfile;




% Assign Defaults to handles;
handles = setParamValues(handles);


newfigTitle = get(handles.figure1,'Name');
newfigTitle = [newfigTitle, ' ', gui_version_str];


handles.figTitle = newfigTitle;
set(handles.figure1,'Name',newfigTitle);

%Adjust the FontSize if on a Mac
increaseFontSizesIfReq(handles);

% Update handles structure
guidata(hObject, handles);


% --- Outputs from this function are returned to the command line.
function varargout = TrackGui_OutputFcn(hObject, eventdata, handles)
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)



varargout{1} = handles.output;

% --- Executes on slider movement.
function imageSlider_Callback(hObject, eventdata, handles)
% hObject    handle to imageSlider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

whatToDraw = get(handles.imagePopup, 'Value');
% Image the selected image
handles.Current.Ix = round(get(hObject,'Value'));
switch whatToDraw
    case 1
        handles.Current.Image = ...
            handles.Data.imageStack(handles.Current.Ix).data;

    case 2
        handles.Current.Image = ...
            handles.Process.filterStack(handles.Current.Ix).data;


end
set(handles.axes1,'NextPlot','replacechildren');
imagesc(handles.Current.Image, handles.Current.clims);

if get(handles.showParticles, 'Value')
    if get(handles.ParticlePopup,'Value') == 1
        if handles.isFitPSF
            plotParticle(handles.Tracking.Particles, ...
                handles.Current.Ix, handles.isFitPSF);
        else
            plotParticle(handles.Tracking.Centroids, ...
                handles.Current.Ix, handles.isFitPSF);
        end
    else
        plotParticle(handles.Tracking.filtParticles, ...
            handles.Current.Ix, handles.isFitPSF);
    end
end

if get(handles.showTracks, 'Value')
    plotTracks(handles.Current.Tracks, handles.Current.Ix);
end

if isfield(handles.Process,'ROIpos')
    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);

end

% Update the image indicator in the panel
set(handles.imageCounter, 'String', ['Image ', num2str(handles.Current.Ix),'/',num2str(handles.Data.nImages)]);

impixelinfo;
% Update handles structure
guidata(hObject, handles);

% --- Executes during object creation, after setting all properties.
function imageSlider_CreateFcn(hObject, eventdata, handles)
% hObject    handle to imageSlider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: slider controls usually have a light gray background.
if isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor',[.9 .9 .9]);
end


% --- Executes on selection change in imagePopup.
function imagePopup_Callback(hObject, eventdata, handles)
% hObject    handle to imagePopup (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = get(hObject,'String') returns imagePopup contents as cell array
%        contents{get(hObject,'Value')} returns selected item from imagePopup


whatToDraw = get(hObject, 'Value');
% Image the selected image
switch whatToDraw
    case 1
        handles.Current.Image = ...
            handles.Data.imageStack(handles.Current.Ix).data;
        handles.Current.clims = handles.Data.clims;
        set(handles.BlackValSlider,'Min',0,'Max',handles.Data.MaxBrightnessStack,'SliderStep',[1/(handles.Data.MaxBrightnessStack-1),10/(handles.Data.MaxBrightnessStack-1)]);
        set(handles.WhiteValSlider,'Min',0,'Max',handles.Data.MaxBrightnessStack,'SliderStep',[1/(handles.Data.MaxBrightnessStack-1),10/(handles.Data.MaxBrightnessStack-1)]);



    case 2
        handles.Current.Image = ...
            handles.Process.filterStack(handles.Current.Ix).data;
        handles.Current.clims = handles.Process.clims;
        set(handles.BlackValSlider,'Min',0,'Max',handles.Process.MaxBrightnessStack,'SliderStep',[1/(handles.Process.MaxBrightnessStack-1),10/(handles.Process.MaxBrightnessStack-1)]);
        set(handles.WhiteValSlider,'Min',0,'Max',handles.Process.MaxBrightnessStack,'SliderStep',[1/(handles.Process.MaxBrightnessStack-1),10/(handles.Process.MaxBrightnessStack-1)]);
end
set(handles.axes1,'NextPlot','replacechildren');
imagesc(handles.Current.Image, handles.Current.clims);

set(handles.BlackValEdit,'String',num2str(handles.Current.clims(1)));
set(handles.BlackValSlider,'Value',handles.Current.clims(1));
set(handles.WhiteValEdit,'String',num2str(handles.Current.clims(2)));
set(handles.WhiteValSlider,'Value',handles.Current.clims(2));

if get(handles.showParticles, 'Value')

    if handles.isFitPSF
        plotParticle(handles.Tracking.Particles, ...
            handles.Current.Ix, handles.isFitPSF);
    else
        plotParticle(handles.Tracking.Centroids, ...
            handles.Current.Ix, handles.isFitPSF);
    end
end

if isfield(handles.Process,'ROIpos')
    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);

end
impixelinfo;
guidata(hObject,handles);


% --- Executes during object creation, after setting all properties.
function imagePopup_CreateFcn(hObject, eventdata, handles)
% hObject    handle to imagePopup (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in showParticles.
function showParticles_Callback(hObject, eventdata, handles)
% hObject    handle to showParticles (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of showParticles

isOn = get(hObject, 'Value');

if isOn
    if handles.isFitPSF
        plotParticle(handles.Tracking.Particles, handles.Current.Ix, ...
            handles.isFitPSF);
    else
        plotParticle(handles.Tracking.Centroids, handles.Current.Ix, ...
            handles.isFitPSF);
    end
else
    delete(findobj(gca,'MarkerSize',12));
end

% --- Executes on button press in showTracks.
function showTracks_Callback(hObject, eventdata, handles)

isOn = get(hObject, 'Value');
if isOn
    plotTracks(handles.Current.Tracks, handles.Current.Ix);
else
    delete(findobj(gca,'Color','g'));
end

function lpEdit_Callback(hObject, eventdata, handles)

function lpEdit_CreateFcn(hObject, eventdata, handles)

if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function hpEdit_Callback(hObject, eventdata, handles)


% --- Executes during object creation, after setting all properties.
function hpEdit_CreateFcn(hObject, eventdata, handles)

if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in filterButton.
function filterButton_Callback(hObject, eventdata, handles)




nFrames = handles.Data.nImages;
width = handles.Data.imageStack(1).width;
height = handles.Data.imageStack(1).height;
loBP = str2double(get(handles.lpEdit,'String'));
hiBP = str2double(get(handles.hpEdit,'String'));

handles.Parameters.Used.Tracking(1) = loBP;
handles.Parameters.Used.Tracking(2) = hiBP;

filtType = get(handles.filterTypePopup,'Value');
handles.Process.filterType = filtType;

statText = handles.StatusText;

filtImageAll = zeros(nFrames.*height,width);
imStack = handles.Data.imageStack;

for i = 1:handles.Data.nImages
    filtStack(i).data = zeros(height,width);
end
fwait = waitbar(0,'Filtering Movie','Name','Filtering');

if handles.useParallel == 1
    fI_min_all = zeros(nFrames,1);
    fI_max_all = zeros(nFrames,1);
    set(statText,'String','Filtering Images In Parallel...');
    drawnow;
    tic;
    waitbar(1,fwait,'Filtering Movie in Parallel')
    parfor i =  1:nFrames

        if filtType == 1 %Bandpass
            filtStack(i).data = ...
                bpass(imStack(i).data, loBP, hiBP);

        % else %LoG
        %     filt_log = fspecialCP3D_MT('2D LoG',hiBP,loBP);
        %     filtStack(i).data = ...
        %         imfilter(double(imStack(i).data), filt_log,'symmetric') *(-1);
        %     filtStack(i).data(filtStack(i).data < 0) = 0;

        end

        fI_min_all(i) = min(filtStack(i).data(:));
        fI_max_all(i) = max(filtStack(i).data(:));


    end
    handles.Process.filterStack = filtStack;
    fI_mn = min(fI_min_all);
    fI_mx = max(fI_max_all);
    

    t = toc;
    
else
    tic;
    for i =  1:nFrames
        waitbar((i-1)/nFrames,fwait,['Filtering Movie frame ', num2str(i), ' of ', num2str(nFrames)]);
        set(statText,'String',['Filtering Image ', num2str(i), ' of ', num2str(nFrames), '...']);
        drawnow;
        if filtType == 1 %Bandpass
            handles.Process.filterStack(i).data = ...
                bpass(handles.Data.imageStack(i).data, loBP, hiBP);

        else %LoG
            filt_log = fspecialCP3D_MT('2D LoG',hiBP,loBP);
            handles.Process.filterStack(i).data = ...
                imfilter(double(handles.Data.imageStack(i).data), filt_log,'symmetric') *(-1);
            handles.Process.filterStack(i).data(handles.Process.filterStack(i).data < 0) = 0;

        end

        firstInd = (i-1).*height + 1;
        lastInd = i.*height;
        filtImageAll(firstInd:lastInd,:) = handles.Process.filterStack(i).data;


        %
        %     bg = [];
        %     for j = 1:size(handles.Process.ROIimage,1)
        %         bg_tmp = handles.Process.filterStack(i).data(handles.Process.ROIimage{j});
        %         bg = [bg; bg_tmp(:)];
        %     end
        %     BG_avg(i,:) = mean(bg);
        %     I_obj(i,:) = calcIntSNR(15,BG_avg(i,:));
        %     handles.Process.filterStack(i).data = imhmax(handles.Process.filterStack(i).data,I_obj(i));
        %
    end
    waitbar(1,fwait);
    t = toc;
    fI_mn = min(filtImageAll(:));
    fI_mx = max(filtImageAll(:));
    
end
%set the color limits for the filtered image
handles.Process.clims = [fI_mn, fI_mx];
th = graythresh(filtImageAll);
th_scale = th*(fI_mx - fI_mn) + fI_mn;


set(handles.StatusText,'String','Filtering Images... Done');
drawnow;
% handles.Process.clims = [min(min(handles.Process.filterStack(1).data))...
%     max(max(handles.Process.filterStack(1).data))];
MaxBrightness = zeros(handles.Data.nImages,1);
for i = 1:handles.Data.nImages
    MaxBrightness(i) = max(handles.Process.filterStack(i).data(:));
end
handles.Process.MaxBrightnessStack = 2*max(MaxBrightness); %give a 100% buffer above the maximum

set(handles.imagePopup, 'Enable', 'on');


if get(handles.imagePopup, 'Value') == 2
    handles.Current.Image = ...
        handles.Process.filterStack(handles.Current.Ix).data;
    handles.Current.clims = handles.Process.clims;
    set(handles.BlackValSlider,'Min',0,'Max',handles.Process.MaxBrightnessStack,'SliderStep',[1/(handles.Process.MaxBrightnessStack-1),10/(handles.Process.MaxBrightnessStack-1)]);
    set(handles.WhiteValSlider,'Min',0,'Max',handles.Process.MaxBrightnessStack,'SliderStep',[1/(handles.Process.MaxBrightnessStack-1),10/(handles.Process.MaxBrightnessStack-1)]);

    set(handles.BlackValEdit,'String',num2str(handles.Current.clims(1)));
    set(handles.BlackValSlider,'Value',handles.Current.clims(1));
    set(handles.WhiteValEdit,'String',num2str(handles.Current.clims(2)));
    set(handles.WhiteValSlider,'Value',handles.Current.clims(2));
    set(handles.axes1,'NextPlot','replacechildren');
    imagesc(handles.Current.Image,handles.Current.clims);
    %     axis image;
end

%Enable the find Peaks controls
if isfield(handles.Process,'ROIpos')
    if ~isempty(handles.Process.ROIpos)
        set(handles.findpeakButton,'Enable','on');
        set(handles.DetectThreshScan,'Enable','on');
    end
end
close(fwait);
set(handles.fitPSF,'Enable','on');
set(handles.thresholdEdit,'Enable','on');
set(handles.windowEdit,'Enable','on');
set(handles.SaveFilterMenu,'Enable','on');

% Update handles structure
guidata(hObject, handles);


% --- Executes on button press in loadButton.
function loadButton_Callback(hObject, eventdata, handles)

% Load the image.
title_str = 'Select stack for read out';
if ~ispc; menu(title_str,'OK'); end
if isfield(handles,'Data') && isfield(handles.Data,'pathName')
    [fileName,pathName]  = uigetfile('*.tif',title_str, handles.Data.pathName);
else
    [fileName,pathName]  = uigetfile('*.tif',title_str);
end
if fileName ~= 0
    set(handles.StatusText,'String','Reading Image...');
    

    fwait = waitbar(0,'Reading TIF Stack','Name','Loading movie');
    drawnow;

    [imageStack, nImages] = TIFread([pathName, fileName]);
    
    waitbar(0.9, fwait, 'Reading TIF Stack','Name','Loading movie');
    set(handles.StatusText,'String','Reading Image...Done');
    drawnow;
    % Reset Data fields;
    handles.Data = [];

    % Update Handles
    handles.Data.fileName = fileName;
    handles.Data.pathName = pathName;
    handles.Data.imageStack = imageStack;
    handles.Data.nImages = nImages;

    % Reset all the fields (opening a new file you will lose the unsaved
    % changes to the current file).

    handles.Process = [];
    handles.Process.ROIClass = [];
    handles.Parameters.Used = [];
    handles.Tracking = [];
    handles.Analysis = [];
    handles.PreAnalysis = [];
    handles.Current = [];
    handles.Current.Ix = 1;
    % Select current image and set colormap limits.
    handles.Current.Image = handles.Data.imageStack(handles.Current.Ix).data;
    handles.Data.clims = [min(min(handles.Current.Image))...
        max(max(handles.Current.Image))];
    handles.Current.clims = handles.Data.clims;
    MaxBrightness = zeros(handles.Data.nImages,1);
    for i = 1:handles.Data.nImages
        MaxBrightness(i) = max(handles.Data.imageStack(i).data(:));
    end
    waitbar(1.0, fwait, 'Reading TIF Stack');
    close(fwait);
    %disable saving functions until tracking is complete
    set(handles.SaveMat,'Enable','off');
    set(handles.SaveToDatabase,'Enable','off');
    set(handles.ExportToWorkSpace,'Enable','off');


    handles.Data.MaxBrightnessStack = 2*max(MaxBrightness); %give a 100% buffer above the maximum
    set(handles.BlackValSlider,'Min',0,'Max',handles.Data.MaxBrightnessStack,'SliderStep',[1/(handles.Data.MaxBrightnessStack-1),10/(handles.Data.MaxBrightnessStack-1)]);
    set(handles.WhiteValSlider,'Min',0,'Max',handles.Data.MaxBrightnessStack,'SliderStep',[1/(handles.Data.MaxBrightnessStack-1),10/(handles.Data.MaxBrightnessStack-1)]);

    set(handles.BlackValEdit,'String',num2str(handles.Current.clims(1)));
    set(handles.BlackValSlider,'Value',handles.Current.clims(1));
    set(handles.WhiteValEdit,'String',num2str(handles.Current.clims(2)));
    set(handles.WhiteValSlider,'Value',handles.Current.clims(2));

    %Reset the ROI list
    set(handles.ROIList,'Value',1);
    set(handles.ROIList,'String','');


    % Enable the image slider
    if handles.Data.nImages > 1
        % Set Minimum of image slider
        set(handles.imageSlider,'Min', handles.Current.Ix);
        % Set Maximum of image slider
        set(handles.imageSlider,'Max', handles.Data.nImages);
        % Set Value of image slider
        set(handles.imageSlider,'Value', handles.Current.Ix);
        % Set Step of image slider
        set(handles.imageSlider, 'SliderStep', [1/(handles.Data.nImages-1)...
            1/(handles.Data.nImages-1)]);
        % Set Image counter
        set(handles.imageCounter, 'String', ['Image ', ...
            num2str(handles.Current.Ix),'/',num2str(handles.Data.nImages)]);
    end

    % Disable the options to visualize filtered images
    set(handles.imagePopup, 'Value',1);
    set(handles.imagePopup, 'Enable', 'off');

    % Disable the otpions to visualize hand checked tracks
    set(handles.TrackPopUp, 'Value',1);
    set(handles.TrackPopUp, 'Enable', 'off');

    % Disable the options to visualize localized particles
    set(handles.showParticles, 'Value', 0);
    set(handles.showParticles, 'Enable', 'off');
    set(handles.filterPartButton,'Enable','off');


    % Disable the options to visualize the tracks
    set(handles.showTracks, 'Value', 0);
    set(handles.showTracks, 'Enable', 'off');

    %Enable the roi button
    set(handles.roiButton,'Enable','on');
    set(handles.LoadROIfromFile,'Enable','on');
    set(handles.StandardROIbutton,'Enable','on');
    set(handles.RemRefImage,'Enable','off');

    %Diable the ROI delete & ROI rename buttons
    set(handles.roiRemovePush,'Enable','off');
    set(handles.roiNamePush,'Enable','off');
    set(handles.ChangeROIClass,'Enable','off');

    %Reset the Classification display
    set(handles.ROIClassCur_text,'String','');


    %Enable the filter button
    set(handles.filterButton,'Enable','on');
    set(handles.filterTypePopup,'Enable','on');
    set(handles.lpEdit,'Enable','on');
    set(handles.hpEdit,'Enable','on');

    % Disable Find Particles and subsequent steps
    set(handles.findpeakButton,'Enable','off');
    set(handles.DetectThreshScan,'Enable','off');
    set(handles.trackButton,'Enable','off');
    set(handles.Track_Preprocess,'Enable','off');
    set(handles.HistD_Analysis,'Enable','off');
    set(handles.MSD_Analysis,'Enable','off');
    set(handles.Bound_Analysis,'Enable','off')
    set(handles.AngleAnalysisButton,'Enable','off');


    % Display current Image

    colormap(gray);
    set(handles.axes1,'NextPlot','replace');
    imagesc(handles.Current.Image, handles.Current.clims);
    axis image;
    set(handles.axes1, 'XTickLabel',[]);
    set(handles.axes1, 'YTickLabel',[]);
    impixelinfo;
    set(handles.ImportMMorphROIs,'Enable','on');
    set(handles.ImportImageJROIs,'Enable','on');

    set(handles.TrackingMethodPopup,'Enable','off');
    set(handles.TrackingMethodPopup,'Value',1);
    set(handles.PixelTcourse,'Enable','off');

    set(handles.ROIareaField,'String','');
    set(handles.ROIareas2clip_menu,'Enable','off');
    set(handles.autoROImenu,'Enable','on');
    set(handles.autoROIsLarge,'Enable','on');

    set(handles.locPrecisionText,'String','Localization Precision: ');
    
    newFigTitle = [handles.figTitle,' - ', handles.Data.fileName];
    set(handles.figure1,'Name',newFigTitle);

    
end
% Update handles structure
guidata(hObject, handles);




function thresholdEdit_Callback(hObject, eventdata, handles)

function thresholdEdit_CreateFcn(hObject, eventdata, handles)

if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end

function windowEdit_Callback(hObject, eventdata, handles)

function windowEdit_CreateFcn(hObject, eventdata, handles)

if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in findpeakbutton.
function findpeakButton_Callback(hObject, eventdata, handles)


% Check if filtered stack is available
if ~isfield(handles.Process,'filterStack') && get(handles.filterTypePopup,'Value') ~= 2
    msgbox('You need to filter the stack first');
    return
end

if ~isfield(handles.Process,'ROIpos')
    msgbox('You need to add an ROI first');
    return
end


% Verify if tracking data is available;
if ~isempty(handles.Tracking)
    answer = questdlg('Tracking data already available. Do you want to overwrite it?',...
        'Overwrite?','Keep', 'Overwrite', 'Keep');
    switch answer
        case 'Overwrite'

            set(handles.showTracks, 'Value', 0);
            set(handles.showTracks, 'Enable', 'off');
            delete(findobj(gca,'Color','g'));
            set(handles.TrackPopUp, 'Value',1);
            set(handles.TrackPopUp, 'Enable', 'off');

            % Empty vectors with Tracking and Analysis data;
            handles.Tracking = [];
            handles.PreAnalysis = [];
            handles.Analysis = [];



    end
end

Threshold = str2double(get(handles.thresholdEdit,'String'));
hiBP = str2double(get(handles.hpEdit,'String'));
windowSz = str2double(get(handles.windowEdit,'String'));
handles.isFitPSF = get(handles.fitPSF, 'Value');


% Set Output Parameters
handles.Parameters.Used.Tracking(3) = Threshold;
handles.Parameters.Used.Tracking(4) = windowSz;

set(handles.StatusText,'String','Locating Centroids based on intensity...');
drawnow;
% Calculate Particles centroids
tic
if get(handles.filterTypePopup,'Value') == 2
    locOptions = handles.Profiles(handles.curProfileID).MTT_params;

    locOptions.roi = [1, 1, handles.Data.imageStack(1).width,handles.Data.imageStack(1).height]; % maybe add ROI if too slow
    locOptions.locParallel = 0;
    locOptions.rLive = 0;
    locOptions.spatialCorrection = 0;

    % locOptions.maxOptimIter = 50;
    locOptions.termTol = -2;
    locOptions.isRadiusTol = 0;
    locOptions.radiusTol = 50;
    locOptions.posTol = 1.5;
    locOptions.w2d = windowSz; %detection box
    

    psfStd = 1.35*...
        0.55*(0.001*handles.Profiles(handles.curProfileID).lambda)/...
        handles.Profiles(handles.curProfileID).objNA/1.17/...
        handles.Profiles(handles.curProfileID).pixelSize/2;
    locOptions.psfStd = psfStd; %PSF width (could be calculated)
    
    handles.Parameters.Used.SLIMfast = locOptions;
    if handles.useParallel == 1
        locOptions.locParallel = 1;
    else
        locOptions.locParallel = 0;
    end

    Centroid = SLIMfast_loc_wrapper(handles.Data.imageStack,locOptions);
    set(handles.PixelTcourse,'Enable','on');
else
    Centroid = findParticles(handles.Process.filterStack, Threshold, hiBP,windowSz,handles.useParallel);
    set(handles.PixelTcourse,'Enable','on');
end




% Check Particles Inside the ROI and fit PSF
if isfield(handles.Process,'ROIpos')
    set(handles.StatusText,'String','Checking which ROIs Particles are in...');
    drawnow;
    CentroidInRoi = InsideROIcheck2(Centroid, handles.Process.ROIimage);

    Centroid = CentroidInRoi;


    if handles.isFitPSF && get(handles.filterTypePopup,'Value') ~= 2  % if the 'Fit PSF to peaks' check box is on

        % fit PSF to peaks
        set(handles.StatusText,'String','Fitting Centroids to 2D Gaussian...');
        drawnow;
        if isempty(Centroid)
            warndlg('No Particles Detected','Nothing Found');
            return;
        end
        Particles = peak_fit_psf(handles.Data.imageStack,...
            Centroid,windowSz,windowSz,handles.useParallel);
        Particles2 = InsideROIcheck2(Particles,handles.Process.ROIimage);
        handles.Tracking.Particles = Particles2;
        plotParticle(Particles2,handles.Current.Ix,handles.isFitPSF);


        set(handles.TrackingMethodPopup,'Enable','on');

        set(handles.SpotTrainMenu,'Enable','on');
        set(handles.filterPartButton,'Enable','on');
        set(handles.PixelTcourse,'Enable','on');

    elseif ~handles.isFitPSF && get(handles.filterTypePopup,'Value') ~= 2 % if the 'Fit PSF to peaks' check box is off

        % Plot positions of the centroids
        plotParticle(Centroid,handles.Current.Ix,handles.isFitPSF);
        set(handles.TrackingMethodPopup,'Enable','off');
        set(handles.TrackingMethodPopup,'Value',1);


    else
        handles.isFitPSF = 1;
        Particles = Centroid;
        handles.Tracking.Particles = Particles;
        set(handles.TrackingMethodPopup,'Enable','on');
        plotParticle(Particles,handles.Current.Ix,handles.isFitPSF);
        set(handles.PixelTcourse,'Enable','on');

    end

else
    if handles.isFitPSF
        set(handles.StatusText,'String','Fitting Centroids to 2D Gaussian...');
        drawnow;
        Particles = peak_fit_psf(handles.Data.imageStack,...
            Centroid,windowSz,windowSz);
        handles.Tracking.Particles = Particles;
        plotParticle(Particles,handles.Current.Ix,handles.isFitPSF);
        set(handles.TrackingMethodPopup,'Enable','on');
        set(handles.TrackingMethodPopup,'Value',1);
        set(handles.SpotTrainMenu,'Enable','on');
        set(handles.filterPartButton,'Enable','on');
        set(handles.PixelTcourse,'Enable','on');


    else
        plotParticle(Centroid,handles.Current.Ix,handles.isFitPSF);
        set(handles.TrackingMethodPopup,'Enable','off');
        set(handles.TrackingMethodPopup,'Value',1);
        set(handles.PixelTcourse,'Enable','on');

    end
end
if handles.isFitPSF
    %Calculate the errors in the particle locations
    particles = handles.Tracking.Particles;
    CI95_xy_px = particles(:,17:18);
    CI95_xy_px(CI95_xy_px(:,1) == 0 | CI95_xy_px(:,2) == 0,:) = [];
    CI95_px = CI95_xy_px.^2;
    CI95_px = sum(CI95_px,2);
    CI95_px = sqrt(CI95_px);

    md_CI95_px = median(CI95_px,'omitnan');
    %convert 95% confidence interval to standard deviation (assumes a
    %normal distribution)
    loc_prec_px = md_CI95_px./1.96;
    pxSize = handles.Parameters.Acquisition.pixelSize;

    loc_prec_nm = loc_prec_px.*pxSize.*1000;

    set(handles.locPrecisionText,'String',['Localization Precision: ', num2str(loc_prec_nm,4), ' nm']);
    nPartUsed = length(CI95_xy_px);
    handles.Tracking.LocPrecision_px = [loc_prec_px,nPartUsed];


else
    set(handles.locPrecisionText,'String','');
    handles.Tracking.LocPrecision_px = [];
end
t = toc;
set(handles.StatusText,'String','Finding Particles Done');
drawnow;
handles.Tracking.Centroids = Centroid;
% handles.Tracking.Peaks = peaks;

set(handles.showParticles, 'Value', 1);
set(handles.showParticles, 'Enable', 'on');
set(handles.ParticlePopup,'Enable','off');
set(handles.ParticlePopup,'Value',1);


if get(handles.TrackingMethodPopup,'Value') ~= 3
    set(handles.jumpEdit,'Enable','on');
    set(handles.shTrackEdit,'Enable','on');
    set(handles.gapsCheck,'Enable','on');
else
    set(handles.shTrackEdit,'Enable','on');

end

set(handles.trackButton,'Enable','on');


handles.arePeaksFiltered = 0;


% Update handles structure
guidata(hObject, handles);

% --- Executes during object creation, after setting all properties.
function jumpEdit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to jumpEdit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end

% --- Executes during object creation, after setting all properties.
function shTrackEdit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to shTrackEdit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in trackButton.
function trackButton_Callback(hObject, eventdata, handles)


if isempty (handles.Tracking)
    errordlg('You need to find the position of the particles first!');
    return
end
% Disable the otpions to visualize hand checked tracks

set(handles.TrackPopUp, 'Value',1);
set(handles.TrackPopUp, 'Enable', 'off');

maxJump = str2double(get(handles.jumpEdit,'String'));
Trackparam.mem = str2double(get(handles.gapsCheck, 'String'));
Trackparam.good = str2double(get(handles.shTrackEdit,'String'));
Trackparam.dim         =  2;
Trackparam.quiet       =  0;

handles.Parameters.Used.Tracking(5) = maxJump;
handles.Parameters.Used.Tracking(6) = Trackparam.mem;
handles.Parameters.Used.Tracking(7) = Trackparam.good;

%Determine the method to use for tracking
TrkMeth =  get(handles.TrackingMethodPopup,'Value');

if handles.arePeaksFiltered == 1
    useFiltParticles = questdlg('Do you want to track only the filtered particles?','Filtered Particles Exist','Filtered','All','Filtered');

else
    useFiltParticles = 'All';
end

if strcmp(useFiltParticles,'Filtered') && handles.isFitPSF
    parts = handles.Tracking.filtParticles;
    handles.Tracking.TrackedFiltParticles = 1;
elseif strcmp(useFiltParticles,'All') && handles.isFitPSF
    parts = handles.Tracking.Particles;
    handles.Tracking.TrackedFiltParticles = 0;
end

if handles.isFitPSF % if particle position has been evaluated via PSF fitting
    if TrkMeth == 1
        Particles = parts(:,[10 11 6 13]);
    elseif TrkMeth == 2
        Particles = parts(:,[10, 17, 11, 18, 7, 14, 6, 13]);
    else
        noise_shot = sqrt(max(parts(:, 9), 0));
        Particles = [parts(:,1), ...
                    parts(:,2), ...
                    parts(:,3), ...
                    noise_shot,...
                    parts(:,9), ...
                    parts(:,8), ...
                    parts(:,6)];
        Particles(:,1:2) = Particles(:,1:2) - 1;
    end
else
    if TrkMeth == 1
        Particles = handles.Tracking.Centroids(:,[1 2 6 7]);
    elseif TrkMeth == 2
        warndlg('Particles must be fit to a 2D Gaussian in order to perform LAP tracking');
        return
    else
        Particles = handles.Tracking.Centroids;
    end
end


set(handles.StatusText,'String','Connecting Particles to Form Tracks...');
drawnow;
if TrkMeth == 1 %Nearest Neighbor


    Particles(Particles(:,1) == 0,:) = [];
    Part_tmp = [];
    for i = 1:max(Particles(:,3))
        PartInCurFrame = Particles(Particles(:,3) == i,:);
        if ~isempty(PartInCurFrame)
            Part_tmp = [Part_tmp; PartInCurFrame];
        else
            addvec = [0 0 i 0];
            Part_tmp = [Part_tmp; addvec];
        end
    end
    Particles = Part_tmp;

    fwait = waitbar(1,'Connecting Particles into Tracks','Name','Linking Particles');
    if isempty(Particles)
        errorcode = 1;
    else
        [Tracks, TrkPtsAdded, errorcode] = trackfunctIG(Particles(:,1:3),maxJump,Trackparam);
    end
    close(fwait);

    if min(errorcode) == 1
        errordlg({'Too Few Particles to track.';...
            'Increase the number of particles or allow for shorter tracks'});
    elseif min(errorcode) == 2
        errordlg({'Too Many particles to track.';...
            'Decrease the number of particles or decrease the max jump allowed'});

    elseif min(errorcode) == 3
        errordlg({'Someone must have messed with the code';...
            'You are in big trouble'});

    elseif min(errorcode) == 4
        errordlg({'It is very difficult for me to track';...
            'especially since the movie you loaded contains only one frame'});

    elseif min(errorcode) == 5
        errordlg({'I did not find any particles';...
            'therefore I cannot track'});

    end
elseif TrkMeth == 2 %LAP
    params.uTrack = handles.Profiles(handles.curProfileID).LAP_params;
    params.uTrack.mem = Trackparam.mem;
    params.uTrack.minTrackLen = Trackparam.good;
    fwait = waitbar(1,'Connecting Particles into Tracks','Name','Linking Particles');
    Tracks = uTrackWrapper(Particles,params.uTrack);
    close(fwait);
else %MTT (SLIMfast)
    %add a dialog box to verify px size & frame interval settings
    % prompt = {'Pixel Size (\mum)','Time Interval (s)','NA',...
    %     'Em Wavelength (nm)','Max. Diffusion Coefficient(\mum^2/s)','Error Rate (10^{value})',...
    %     'Deflation Loops','Averaging Time Window','Min. Intensity','Counts/photon'};
    % if isfield(handles.Parameters.Acquisition, 'NA')
    %     NA_def = handles.Parameters.Acquisition.NA;
    % else
    %     NA_def = 1.49;
    % end
    % if isfield(handles.Parameters.Acquisition,'EmWavelength')
    %     EmLambda_def = handles.Parameters.Acquisition.EmWavelength;
    % else
    %     EmLambda_def = 670;
    % end
    % maxJump = str2double(get(handles.jumpEdit,'String'));
    % maxD_def = calcDfromJump(maxJump,...
    %     handles.Parameters.Acquisition.pixelSize,...
    %     handles.Parameters.Acquisition.frameTime,...
    %     4);
    % dlgtitle = 'Tracking Parameters';
    % definputs = {num2str(handles.Parameters.Acquisition.pixelSize), ...
    %     num2str(handles.Parameters.Acquisition.frameTime),...
    %     num2str(NA_def),num2str(EmLambda_def),num2str(maxD_def),'-6','1',...
    %     '10','0','20.2'};
    % opts.Interpreter = 'tex';
    % trkInputs = inputdlg(prompt,dlgtitle,1,definputs,opts);
    % if isempty(trkInputs)
    %     return
    % end
    % handles.Parameters.Acquisition.NA = str2double(trkInputs{3});
    % handles.Parameters.Acquisition.EmWavelength = str2double(trkInputs{4});
    options = handles.Profiles(handles.curProfileID).MTT_params;
    options.pxSize = handles.Profiles(handles.curProfileID).pixelSize;
    options.frameSize = handles.Profiles(handles.curProfileID).frameTime*1000;
    options.windowSz = handles.Parameters.Used.Tracking(4);
    options.goodTr = Trackparam.good;
    % options.Dmax = str2double(trkInputs{5});
    % options.errorRate = str2double(trkInputs{6});
    % options.dfltnLoops = str2double(trkInputs{7});
    % options.statWin = str2double(trkInputs{8});
    % options.minInt = str2double(trkInputs{9});
    % options.cntsPerPhoton = str2double(trkInputs{10});

    % handles.Parameters.Acquisition.pixelSize = str2double(trkInputs{1});
    % handles.Parameters.Acquisition.frameTime = str2double(trkInputs{2});


    psfStd = 1.35*...
        0.55*(0.001*handles.Profiles(handles.curProfileID).lambda)/...
        handles.Profiles(handles.curProfileID).objNA/1.17/...
        options.pxSize/2;
    options.psfStd = psfStd;
    options.T_off = -1*str2double(get(handles.gapsCheck,'String'));

    % options.searchExpFac = 1.2;
    % options.maxComp = 3;
    % options.intLawWeight = 0.9;
    % options.diffLawWeight = 0.5;

    options.trackStart = 1;
    options.trackEnd = inf;
    options.roi = [0 0 handles.Data.imageStack(1).width...
        handles.Data.imageStack(1).height];
    options.isThreshDensity = 0;
    options.isThreshSNR = 0;
    options.isThreshLocPrec = 0;
    options.hROI = [];

    options.minLoc = 0;
    options.maxLoc = inf;
    options.minSNR = 0;
    options.maxSNR = inf;

    %save the settings to handles for posterity
    % handles.Parameters.Used.MTT_Tracking = options;
    fwait = waitbar(1,'Connecting Particles into Tracks','Name','Linking Particles');
    Tracks = SLIMfast_trk_wrapper(Particles,handles.Data.imageStack,options);
    close(fwait);

end

if (TrkMeth == 1 && min(errorcode) == 0 && ~isempty(Tracks)) || (TrkMeth == 2 && ~isempty(Tracks)) || (TrkMeth == 3 && ~isempty(Tracks))

    Tracks = InsideROIcheck2(Tracks,handles.Process.ROIimage); %not



    handles.Tracking.Tracks = Tracks;
    handles.Current.Tracks = handles.Tracking.Tracks;

    %Add New Track points to particle list.
    if handles.isFitPSF
        if strcmp(useFiltParticles,'Filtered')
            ParticlesNew = handles.Tracking.filtParticles;
        else
            ParticlesNew = handles.Tracking.Particles;
        end

        x_ind = 10;
        y_ind = 11;
    else
        ParticlesNew = handles.Tracking.Centroids;
        x_ind = 1;
        y_ind = 2;
    end
    Particles = ParticlesNew;

    for i = 1:size(Tracks,1)
        x_pos = Tracks(i,1);
        y_pos = Tracks(i,2);
        frame_num = Tracks(i,3);

        pIx1 = find(Particles(:,x_ind) == x_pos & ...
            Particles(:,y_ind) == y_pos & ...
            Particles (:,6) == frame_num,1,'first');
        if isempty(pIx1)
            ParticleAdd(:,1) = x_pos;
            ParticleAdd(:,2) = y_pos;
            ParticleAdd(:,6) = frame_num;
            if handles.isFitPSF
                ParticleAdd(:,10:11) = ParticleAdd(:,1:2);
                ParticleAdd(:,12) = 0;
                if isfield(handles.Process,'ROIpos')
                    ParticleAdd(:,13) = 0;
                    ParticleAdd(:,14:18) = zeros(1,5);
                end
            else
                if isfield(handles.Process,'ROIpos')
                    ParticleAdd(:,7) = 0;
                end
            end

            ParticlesNew = [ParticlesNew; ParticleAdd];
        end


    end
    ParticlesNew = InsideROIcheck2(ParticlesNew,handles.Process.ROIimage);
    if handles.isFitPSF
        ParticlesNew = sortrows(ParticlesNew,[6,13]);
        if strcmp(useFiltParticles,'Filtered')
            handles.Tracking.filtParticles = ParticlesNew;
        else
            handles.Tracking.Particles = ParticlesNew;
        end
    else
        ParticlesNew = sortrows(ParticlesNew,[6,7]);
        handles.Tracking.Centroids = ParticlesNew;
    end




    set(handles.showTracks, 'Enable', 'on');
    set(handles.showTracks, 'Value', 1);
    %Enable MAnual checking & analysis

    set(handles.CheckTrackMenu,'Enable','on')

    set(handles.Track_Preprocess,'Enable','on');
%     set(handles.HistD_Analysis,'Enable','on');
%     set(handles.Bound_Analysis,'Enable','on');
%     set(handles.Export_Params,'Enable','on');

    if isfield(handles.Process,'ROICentroid')
        handles.Tracking.TracksROI = [];

        for i = 1:max(handles.Tracking.Tracks(:,4))
            curTrack = handles.Tracking.Tracks(handles.Tracking.Tracks(:,4) == i,:);
            curTrack2 = curTrack;
            curROI = curTrack(1,5);
            ROICentroid = handles.Process.ROICentroid(curROI,:);


            for j = 1:size(curTrack2,1)

                im_num = curTrack2(j,3);
                curPt = curTrack2(j,1:2);
                ROICenter = ROICentroid{:,im_num};
                if isempty(ROICenter)
                    ROICenter = [0,0];
                end
                CentDist = sqrt((curPt(1,1) - ROICenter(:,1)).^2 + (curPt(1,2) - ROICenter(:,2)).^2);

                %                 outline = imdilate(handles.Process.ROIimage{curROI,im_num},strel('disk',1)) - handles.Process.ROIimage{curROI,im_num};
                %                 [x,y] = find(outline > 0);
                %                 EdgeDist = sqrt((curPt(1,1) - y).^2 + (curPt(1,2) - x).^2);
                ind = find(CentDist == min(CentDist));
                %                 x1 = x(ind);
                %                 y1 = y(ind);
                curTrack2(j,1) = curTrack2(j,1) - ROICenter(ind,1);
                curTrack2(j,2) = curTrack2(j,2) - ROICenter(ind,2);
            end
            handles.Tracking.TracksROI = [handles.Tracking.TracksROI; curTrack2];
        end
    end
    plotTracks(handles.Current.Tracks, handles.Current.Ix);
end

handles.Tracking.Method = TrkMeth;
set(handles.StatusText,'String','Connecting Particles to Form Tracks...Done');
drawnow;
% Update handles structure
guidata(hObject, handles);




% --- Executes on button press in roiButton.
function roiButton_Callback(hObject, eventdata, handles)


%Determine state of buttons
showPart_select = get(handles.showParticles,'Value');
showPart_enable = get(handles.showParticles,'Enable');

% Disable the options to visualize localized particles
set(handles.showParticles, 'Value', 0);
set(handles.showParticles, 'Enable', 'off');

%Disable the imagePopup
imageType_enable = get(handles.imagePopup,'Enable');
set(handles.imagePopup,'Enable','off');

% Disable the ROI buttons
set(handles.roiButton, 'Enable', 'off');
%get the current state of the other ROI buttons
ROIrem_enable = get(handles.roiRemovePush,'Enable');
ROIname_enable = get(handles.roiNamePush,'Enable');
ROIcopy_enable = get(handles.CopyROI,'Enable');
set(handles.CopyROI,'Enable','off');
set(handles.roiRemovePush,'Enable','off');
set(handles.roiNamePush,'Enable','off');
set(handles.LoadROIfromFile,'Enable','off');
set(handles.StandardROIbutton,'Enable','off');


TrackPop_enable = get(handles.showTracks,'Enable');
% Disable the otpions to visualize hand checked tracks

set(handles.TrackPopUp, 'Enable', 'off');

showTrack_select = get(handles.showTracks,'Value');
showTrack_enable = get(handles.showTracks,'Enable');
% Disable the options to visualize the tracks
set(handles.showTracks, 'Value', 0);
set(handles.showTracks, 'Enable', 'off');
delete(findobj(gca,'Color','g'));

%Disable the Brightness controls
set(handles.BlackValEdit,'Enable','off');
set(handles.BlackValSlider,'Enable','off');
set(handles.WhiteValEdit,'Enable','off');
set(handles.WhiteValSlider,'Enable','off');
set(handles.AdjCntr,'Enable','off');

% Ask if you want to load a reference image for selecting the ROI
if ~isfield(handles.Process,'RefImage') || isempty(handles.Process.RefImage)
    answer = questdlg('Do you want to open a reference image');
else
    answer = 'Yes';
end

switch answer
    case 'Yes'
        %Open the reference image
        if ~isfield(handles.Process,'RefImage') || isempty(handles.Process.RefImage)
            title_str = 'Open Reference Image';
            if ~ispc; menu(title_str,'OK'); end
            [fileName, pathName]= ...
                uigetfile ('.tif',title_str, handles.Data.pathName);
            if fileName == 0
                set(handles.roiButton, 'Enable', 'on');
                return
            else
                [StackRef_stack, nImages] = TIFread([pathName, fileName]);
                RefDesc = 'Sum of Other';
                changeDesc_flag = 1;
            end




        else
            StackRef_stack(1).data = handles.Process.RefImage;
            nImages = 1;
            RefDesc = get(handles.RefImageDescription,'String');
            changeDesc_flag = 0;
        end


    case 'No'
        %Calculate average projection of the images
        if get(handles.imagePopup,'Value') == 1
            StackRef_stack = handles.Data.imageStack;
            nImages = handles.Data.nImages;
            RefDesc = 'Sum of Original';
            changeDesc_flag = 1;

        else
            StackRef_stack = handles.Process.filterStack;
            nImages = handles.Data.nImages;
            RefDesc = 'Sum of Filtered';
            changeDesc_flag = 1;

        end


    case 'Cancel'
        % Enable the ROI button

        set(handles.roiButton, 'Enable', 'on');
        set(handles.BlackValEdit,'Enable','on');
        set(handles.BlackValSlider,'Enable','on');
        set(handles.WhiteValEdit,'Enable','on');
        set(handles.WhiteValSlider,'Enable','on');
        set(handles.AdjCntr,'Enable','on');
        return

end
for imgIx = 1:nImages
    StackRef(:,:,imgIx) = double(StackRef_stack(imgIx).data);
end
if ~isfield(handles.Process,'RefImage') || isempty(handles.Process.RefImage)
    answer = questdlg('What type of projection do you want to use for the Reference Image','Projection Type','Sum','Maximum','Sum');
else
    answer = 'Sum';
end

switch answer
    case 'Sum'
        SumImage = sum(StackRef,3);

    case 'Maximum'
        SumImage = max(StackRef,[],3);
        if changeDesc_flag == 1
            RefDesc = ['Max', RefDesc(4:end)];
        end

end
set(handles.RefImageDescription,'String',RefDesc);



if isfield(handles.Process,'RefImageLims')
    projlims = handles.Process.RefImageLims;
else
    projlims = [min(min(SumImage(SumImage > 0))) max(max(SumImage))];
end


if isfield(handles.Analysis,'HistD')||isfield(handles.Analysis,'BoundF')
    rmDataAns = questdlg('Analysis data already exists that will be removed if you specify a new ROI. Proceed?','Existing Data');
    switch rmDataAns
        case 'Yes'
            handles.Analysis = [];
        case 'No'
            return
    end


end


%Plot average projection of the stack
set(handles.axes1,'NextPlot','replacechildren');
imagesc(SumImage, projlims);
adjustLims = questdlg('Do you want to adjust the brightness of the reference image','B & C');
while strcmp(adjustLims,'Yes')
    defBW = {num2str(projlims(1)),num2str(projlims(2))};
    num_lines = 1;
    prompt = {'Black','White'};
    black_white = inputdlg(prompt,'Adjust extrema',num_lines,defBW);
    projlims = [str2double(black_white{1}),str2double(black_white{2})];
    set(handles.axes1,'NextPlot','replacechildren');
    imagesc(SumImage, projlims);
    handles.Process.RefImageLims = projlims;
    adjustLims = questdlg('Do you want to adjust the brightness of the reference image','B & C');
end

if isfield(handles.Process,'ROIpos')
    nROIs = size(handles.Process.ROIpos,1);
    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);

else
    nROIs = 0;
end
set(handles.StatusText,'String','Select the vertices of the ROI');
drawnow;

hPoly = drawpolygon;
if isempty(hPoly.Position)
    set(handles.roiButton, 'Enable', 'on');
    set(handles.roiRemovePush,'Enable',ROIrem_enable);
    set(handles.roiNamePush,'Enable',ROIname_enable);
    set(handles.CopyROI,'Enable',ROIcopy_enable);
    set(handles.imagePopup,'Enable',imageType_enable);
    set(handles.LoadROIfromFile,'Enable','on');
    set(handles.StandardROIbutton,'Enable','on');
    set(handles.axes1,'NextPlot','replacechildren');
    imagesc(handles.Current.Image, handles.Current.clims);
    set(handles.showParticles,'Enable',showPart_enable);
    set(handles.showTracks,'Enable',showTrack_enable);
    set(handles.BlackValEdit,'Enable','on');
    set(handles.BlackValSlider,'Enable','on');
    set(handles.WhiteValEdit,'Enable','on');
    set(handles.WhiteValSlider,'Enable','on');
    set(handles.AdjCntr,'Enable','on');
    if get(handles.showParticles, 'Value')
        if handles.isFitPSF
            plotParticle(handles.Tracking.Particles, ...
                handles.Current.Ix, handles.isFitPSF);
        else
            plotParticle(handles.Tracking.Centroids, ...
                handles.Current.Ix, handles.isFitPSF);
        end
    end

    if get(handles.showTracks, 'Value')
        plotTracks(handles.Current.Tracks, handles.Current.Ix);
    end

    if isfield(handles.Process,'ROIpos')
        if size(handles.Process.ROIpos,2) > 1
            ROI = handles.Process.ROIpos(:,handles.Current.Ix);
        else
            ROI = handles.Process.ROIpos(:,1);
        end
        plotROI(ROI);

    end
    return
end

for i = 1:nROIs+1
    ROI_label_def = {['ROI' num2str(i)]};
    if nROIs > 0 
        ROI_list = get(handles.ROIList,'String');
        j = 1;
        while ~strcmp(ROI_label_def,ROI_list{j,:}) && j < nROIs
            j = j + 1;
        end
        if j == nROIs && ~strcmp(ROI_label_def,ROI_list{j,:})
            break
        end
        
    end
end

ROI_label = inputdlg('Create a label for the new ROI:','ROI label',1,ROI_label_def);

if ~isempty(ROI_label)
    ROI_list = get(handles.ROIList,'String');
    if isempty(ROI_list)
        ROI_list = cell(1);
        ROI_list{1,:} = ROI_label{1,:};
    else
        ROI_list{nROIs+1,:} = ROI_label{1,:};
    end
    set(handles.ROIList,'String',ROI_list);
    set(handles.ROIList,'Value',nROIs+1);
    if isfield(handles.Process,'ROIpos')
        for j = 1:size(handles.Process.ROIpos,2)
            handles.Process.ROIpos{nROIs+1,j} = hPoly.Position;
            handles.Process.ROIimage{nROIs+1,j} = createMask(hPoly);
            handles.Process.ROIarea_px(nROIs+1,j) = sum(sum(handles.Process.ROIimage{nROIs+1,j}));
        end
    else
        handles.Process.ROIpos{nROIs+1,1} = hPoly.Position;
        handles.Process.ROIimage{nROIs+1,1} = createMask(hPoly);
        handles.Process.ROIarea_px(nROIs+1,1) = sum(sum(handles.Process.ROIimage{nROIs+1,1}));
    end

    handles.Process.ROIlabel = get(handles.ROIList,'String');
    delete(hPoly);
    set(handles.axes1,'NextPlot','replacechildren');
    imagesc(handles.Current.Image, handles.Current.clims);
    %     axis image;
    if isfield(handles.Process,'ROIpos')
        if size(handles.Process.ROIpos,2) > 1
            ROI = handles.Process.ROIpos(:,handles.Current.Ix);
        else
            ROI = handles.Process.ROIpos(:,1);
        end
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);

    handles.Process.RefImage = SumImage;
    
    set(handles.RemRefImage,'Enable','on');
    %Reassign Particle, Centroid & Tracking data
    if isfield(handles.Tracking,'Particles')
        handles.Tracking.Particles = InsideROIcheck2(handles.Tracking.Particles,handles.Process.ROIimage,0);
    end

    if isfield(handles.Tracking,'Centroids')
        handles.Tracking.Centroids = InsideROIcheck2(handles.Tracking.Centroids,handles.Process.ROIimage,0);
    end

    if isfield(handles.Tracking,'Tracks')
        handles.Tracking.Tracks = InsideROIcheck2(handles.Tracking.Tracks,handles.Process.ROIimage,0);
    end

    if isfield(handles.Tracking,'CheckTracks')
        handles.Tracking.CheckTracks = InsideROIcheck2(handles.Tracking.CheckTracks,handles.Process.ROIimage,0);
    end

    if isfield(handles.Tracking,'CheckParticles')
        handles.Tracking.Particles = InsideROIcheck2(handles.Tracking.CheckParticles,handles.Process.ROIimage,0);
    end

    if isfield(handles,'PreAnalysis')
        if isfield(handles.PreAnalysis,'Tracks_um')
            pixelSize = handles.Parameters.Acquisition.pixelSize;

            fileName = [handles.Data.pathName,handles.Data.fileName];
            if isfield(handles.Tracking,'CheckTracks')
                if size(handles.Tracking.CheckTracks,1) == size(handles.PreAnalysis.Tracks_um,1)
                    handles.PreAnalysis.Tracks_um(:,5) = handles.Tracking.CheckTracks(:,5);
                else
                    [Tracks_um, NParticles, IntensityHist] = preProcess_noGUI(handles.Tracking.CheckTracks,handles.Data.imageStack,...
                        handles.Tracking.CheckParticles, pixelSize, handles.Data.nImages, fileName,handles.Process.ROIpos);
                    handles.PreAnalysis.Tracks_um = Tracks_um;
                    handles.PreAnalysis.NParticles = NParticles;
                    handles.PreAnalysis.IntensityHist = IntensityHist;
                end
            else
                if size(handles.Tracking.Tracks,1) == size(handles.PreAnalysis.Tracks_um,1)
                    handles.PreAnalysis.Tracks_um(:,5) = handles.Tracking.Tracks(:,5);
                else
                    [Tracks_um, NParticles, IntensityHist] = preProcess_noGUI(handles.Tracking.Tracks,handles.Data.imageStack,...
                        handles.Tracking.Particles, pixelSize, handles.Data.nImages, fileName,handles.Process.ROIpos);
                    handles.PreAnalysis.Tracks_um = Tracks_um;
                    handles.PreAnalysis.NParticles = NParticles;
                    handles.PreAnalysis.IntensityHist = IntensityHist;
                end
            end
        end
        if isfield(handles.PreAnalysis,'NParticles')
            nparticles = handles.PreAnalysis.NParticles;
            nparticles(:,end+1) = zeros(size(nparticles,1),1);
            handles.PreAnalysis.NParticles = nparticles;
        end
    end
    % Enable the ROI buttons
    set(handles.roiButton, 'Enable', 'on');
    set(handles.roiRemovePush,'Enable','on');
    set(handles.roiNamePush,'Enable','on');
    set(handles.LoadROIfromFile,'Enable','on');
    set(handles.StandardROIbutton,'Enable','on');
    set(handles.CopyROI,'Enable','on');

    if isfield(handles.Process,'filterStack')
        if ~isempty(handles.Process.filterStack)
            set(handles.findpeakButton,'Enable','on')
            set(handles.imagePopup,'Enable','on');
        end
    end
    set(handles.BlackValEdit,'Enable','on');
    set(handles.BlackValSlider,'Enable','on');
    set(handles.WhiteValEdit,'Enable','on');
    set(handles.WhiteValSlider,'Enable','on');
    set(handles.AdjCntr,'Enable','on');

    set(handles.showParticles, 'Enable', showPart_enable);
    set(handles.showParticles,'Value',showPart_select);

    set(handles.showTracks, 'Enable', showTrack_enable);
    set(handles.showTracks,'Value',showTrack_select);

    set(handles.showTracks,'Enable',TrackPop_enable);
    if showPart_select == 1
        if handles.isFitPSF
            plotParticle(handles.Tracking.Particles, handles.Current.Ix, ...
                handles.isFitPSF);
        else
            plotParticle(handles.Tracking.Centroids, handles.Current.Ix, ...
                handles.isFitPSF);
        end
    end

    if showTrack_select == 1
        plotTracks(handles.Current.Tracks, handles.Current.Ix);
    end

    %Add classes if desired
    if isempty(handles.Process.ROIClass)

        AddClassAns = questdlg('Do you want to separate the ROIs into 2 or more classifications?', 'Classify ROIs','Yes','No','Cancel','No');
        if strcmp(AddClassAns,'Cancel')
            delete(hPoly);
            set(handles.roiButton, 'Enable', 'on');
            set(handles.roiRemovePush,'Enable',ROIrem_enable);
            set(handles.roiNamePush,'Enable',ROIname_enable);
            set(handles.CopyROI,'Enable',ROIcopy_enable);
        elseif strcmp(AddClassAns,'No')
            handles.Process.ROIClass = {};
            set(handles.ChangeROIClass,'Enable','on');
        else
            ClassName = inputdlg('Specify the name of the new class:','New Classification',1,{'Nucleus'});
            handles.Process.ROIClass = cell(size(handles.Process.ROIpos));
            for i = 1:length(handles.Process.ROIpos)-1
                handles.Process.ROIClass{i,:} = {''};
            end

            handles.Process.ROIClass{end,:} = ClassName(1);
            handles.Process.AllROIClasses = ClassName(1);
            set(handles.ROIClassCur_text,'String',ClassName{1});
            set(handles.ChangeROIClass,'Enable','on');
        end
    elseif iscell(handles.Process.ROIClass{1,:})
        ROIstring = handles.Process.AllROIClasses;
        ROIstring{end+1,1} = 'New...';
        ROIidx = ROIClassChooseDlg(ROIstring);
        if ROIidx < size(ROIstring,1)
            handles.Process.ROIClass{end+1,:} = ROIstring(ROIidx,:);
        else
            ClassName = inputdlg('Specify the name of the new class:','New Classification',1,{'Nucleus'});
            %Need to verify that it is really new
            isnew = 1;
            for i = 1:size(handles.Process.AllROIClasses,1)
                if strcmpi(ClassName{1},handles.Process.AllROIClasses{i,:})
                    isnew = 0;
                    break;
                end
            end
            if isnew == 1
                handles.Process.AllROIClasses = [handles.Process.AllROIClasses; ClassName(1)];
                handles.Process.ROIClass{end+1,:} = ClassName(1);
            else
                handles.Process.ROIClass{end+1,:} = handles.Process.AllROIClasses(i,:);
            end


        end
        set(handles.ROIClassCur_text,'String',handles.Process.ROIClass{end,:});
        set(handles.ChangeROIClass,'Enable','on');
    else
        set(handles.ROIClassCur_text,'String','Not defined');
        set(handles.ChangeROIClass,'Enable','on');
    end

else
    delete(hPoly);
    set(handles.roiButton, 'Enable', 'on');
    set(handles.roiRemovePush,'Enable',ROIrem_enable);
    set(handles.roiNamePush,'Enable',ROIname_enable);
    set(handles.CopyROI,'Enable',ROIcopy_enable);
    set(handles.imagePopup,'Enable',imageType_enable);
    set(handles.LoadROIfromFile,'Enable','on');
    set(handles.StandardROIbutton,'Enable','on');
    set(handles.axes1,'NextPlot','replacechildren');
    imagesc(handles.Current.Image, handles.Current.clims);
    set(handles.showParticles,'Enable',showPart_enable);
    set(handles.showTracks,'Enable',showTrack_enable);
    set(handles.BlackValEdit,'Enable','on');
    set(handles.BlackValSlider,'Enable','on');
    set(handles.WhiteValEdit,'Enable','on');
    set(handles.WhiteValSlider,'Enable','on');
    set(handles.AdjCntr,'Enable','on');
    if get(handles.showParticles, 'Value')
        if handles.isFitPSF
            plotParticle(handles.Tracking.Particles, ...
                handles.Current.Ix, handles.isFitPSF);
        else
            plotParticle(handles.Tracking.Centroids, ...
                handles.Current.Ix, handles.isFitPSF);
        end
    end

    if get(handles.showTracks, 'Value')
        plotTracks(handles.Current.Tracks, handles.Current.Ix);
    end

    if isfield(handles.Process,'ROIpos')
        if size(handles.Process.ROIpos,2) > 1
            ROI = handles.Process.ROIpos(:,handles.Current.Ix);
        else
            ROI = handles.Process.ROIpos(:,1);
        end
        plotROI(ROI);

    end


end
%update the ROI area if needed
if isfield(handles.Process,'ROIpos')
    ROIVal = get(handles.ROIList,'Value');
    if size(handles.Process.ROIpos,2) > 1
        ROIarea_px = sum(sum(handles.Process.ROIimage{ROIVal,handles.Current.Ix}));
    else
        ROIarea_px = sum(sum(handles.Process.ROIimage{ROIVal}));
    end


    px_len = handles.Parameters.Acquisition.pixelSize;
    px_area = px_len.^2;

    ROIarea_um = px_area.*ROIarea_px;
    str = sprintf('%3.2d pixels, %3.1f sq. um', ROIarea_px,ROIarea_um);
    set(handles.ROIareaField,'String', str);

    set(handles.ROIareas2clip_menu,'Enable','on');

end

set(handles.StatusText,'String','');
drawnow;


% Update handles structure
guidata(hObject, handles);



function Intensity_thr_Callback(hObject, eventdata, handles)
% hObject    handle to Intensity_thr (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of Intensity_thr as text
%        str2double(get(hObject,'String')) returns contents of Intensity_thr as a double


% --- Executes during object creation, after setting all properties.
function Intensity_thr_CreateFcn(hObject, eventdata, handles)
% hObject    handle to Intensity_thr (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function sigmaLow_Callback(hObject, eventdata, handles)
% hObject    handle to sigmaLow (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of sigmaLow as text
%        str2double(get(hObject,'String')) returns contents of sigmaLow as a double


% --- Executes during object creation, after setting all properties.
function sigmaLow_CreateFcn(hObject, eventdata, handles)
% hObject    handle to sigmaLow (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function sigmaHigh_Callback(hObject, eventdata, handles)
% hObject    handle to sigmaHigh (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of sigmaHigh as text
%        str2double(get(hObject,'String')) returns contents of sigmaHigh as a double


% --- Executes during object creation, after setting all properties.
function sigmaHigh_CreateFcn(hObject, eventdata, handles)
% hObject    handle to sigmaHigh (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in filterPeaks.
function filterPeaks_Callback(hObject, eventdata, handles)

if handles.arePeaksFiltered
    allParticles = handles.Tracking.allParticles;

else
    allParticles = handles.Tracking.Particles;
end

filterPkPar(1) = str2double(get(handles.Intensity_thr,'String'));
filterPkPar(2) = str2double(get(handles.sigmaLow,'String'));
filterPkPar(3) = str2double(get(handles.sigmaHigh,'String'));

Particles = filterPeaks(allParticles, filterPkPar);


plotParticle(Particles,handles.Current.Ix, handles.isFitPSF)

handles.Tracking.Particles = Particles;
handles.Tracking.allParticles = allParticles;
handles.arePeaksFiltered = 1;

% Update handles structure
guidata(hObject, handles);



% --- Executes on button press in gapsCheck.
function gapsCheck_Callback(hObject, eventdata, handles)
% hObject    handle to gapsCheck (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of gapsCheck


% --- Executes on selection change in xPlot.
function xPlot_Callback(hObject, eventdata, handles)
% hObject    handle to xPlot (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = get(hObject,'String') returns xPlot contents as cell array
%        contents{get(hObject,'Value')} returns selected item from xPlot


% --- Executes during object creation, after setting all properties.
function xPlot_CreateFcn(hObject, eventdata, handles)
% hObject    handle to xPlot (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on selection change in yPlot.
function yPlot_Callback(hObject, eventdata, handles)
% hObject    handle to yPlot (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = get(hObject,'String') returns yPlot contents as cell array
%        contents{get(hObject,'Value')} returns selected item from yPlot


% --- Executes during object creation, after setting all properties.
function yPlot_CreateFcn(hObject, eventdata, handles)
% hObject    handle to yPlot (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in PlotVariables.
function PlotVariables_Callback(hObject, eventdata, handles)
% hObject    handle to PlotVariables (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


whatX = get(handles.xPlot, 'Value');
whatY = get(handles.yPlot, 'Value');

if handles.arePeaksFiltered
    plotVariables(whatX,whatY, handles.Tracking.allParticles, handles.Tracking.Particles);
else
    plotVariables(whatX,whatY, handles.Tracking.Particles);
end



function shTrackEdit_Callback(hObject, eventdata, handles)
% hObject    handle to shTrackEdit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of shTrackEdit as text
%        str2double(get(hObject,'String')) returns contents of shTrackEdit
%        as a double


function jumpEdit_Callback(hObject, eventdata, handles)
% hObject    handle to jumpEdit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of jumpEdit as text
%        str2double(get(hObject,'String')) returns contents of jumpEdit as
%        a double


% --- Executes on button press in fitPSF.
function fitPSF_Callback(hObject, eventdata, handles)
% hObject    handle to fitPSF (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of fitPSF


% --------------------------------------------------------------------
function SetPar_Callback(hObject, eventdata, handles)
% hObject    handle to SetPar (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)



% --------------------------------------------------------------------
function SetAcqPar_Callback(hObject, eventdata, handles)
% hObject    handle to SetAcqPar (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
QT_location = getQuantiTrackLoc();
paramTab = 1; %Opens with Acquisition tab
profileEditor_gui = QuantiTrack_SetParams_App(handles.figure1, handles.Profiles,...
    handles.curProfileID,QT_location, paramTab, get(gcf,'Position'));

waitfor(profileEditor_gui);

%Retrieve the preprocessing results
OUTvars = getappdata(handles.figure1,'QuantiTrackParamEditorVals');
if ~isempty(OUTvars)
    handles.Profiles = OUTvars{1};
    handles.curProfileID = OUTvars{2};
    
    handles = setParamValues(handles);
end


% Update handles structure
guidata(hObject, handles);





% --------------------------------------------------------------------
function SetCheckPar_Callback(hObject, eventdata, handles)
% hObject    handle to SetCheckPar (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

QT_location = getQuantiTrackLoc();
paramTab = 2; %Opens with Checking tab
profileEditor_gui = QuantiTrack_SetParams_App(handles.figure1, handles.Profiles,...
    handles.curProfileID,QT_location, paramTab, get(gcf,'Position'));

waitfor(profileEditor_gui);

%Retrieve the preprocessing results
OUTvars = getappdata(handles.figure1,'QuantiTrackParamEditorVals');
if ~isempty(OUTvars)
    handles.Profiles = OUTvars{1};
    handles.curProfileID = OUTvars{2};
    
    handles = setParamValues(handles);
end

% Update handles structure
guidata(hObject, handles);



% --------------------------------------------------------------------
function SetAnPar_Callback(hObject, eventdata, handles)
% hObject    handle to SetAnPar (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

QT_location = getQuantiTrackLoc();
paramTab = 3; %Opens with Analysis tab
profileEditor_gui = QuantiTrack_SetParams_App(handles.figure1, handles.Profiles,...
    handles.curProfileID,QT_location, paramTab, get(gcf,'Position'));

waitfor(profileEditor_gui);

%Retrieve the preprocessing results
OUTvars = getappdata(handles.figure1,'QuantiTrackParamEditorVals');
if ~isempty(OUTvars)
    handles.Profiles = OUTvars{1};
    handles.curProfileID = OUTvars{2};
    
    handles = setParamValues(handles);
end


% Update handles structure
guidata(hObject, handles);


% --------------------------------------------------------------------
function LoadMat_Callback(hObject, eventdata, handles)
% hObject    handle to LoadMat (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Open MatLab file and get variables
if ~isfield(handles,'Data') || ~isfield(handles.Data,'pathName') || isempty(handles.Data.pathName)
    def_path = pwd;
else
    def_path = handles.Data.pathName;
end
title_str = 'Select Matlab File with tracked data';
if ~ispc; menu(title_str,'OK'); end
[FileName,PathName,FilterIndex] = ...
    uigetfile('.mat',title_str,def_path);

if FileName ~=0
    set(handles.StatusText,'String','Loading Tracking data file...');
    drawnow;
    ListVar = whos('-file',[PathName,FileName]);
    
else
    return
end
% Reset the data content of the GUI
handles.Process = [];
handles.Parameters.Used = [];
handles.Tracking = [];
handles.Analysis = [];
handles.PreAnalysis = [];
handles.Current = [];
handles.Current.Ix = 1;
handles.isFitPSF = 0;
handles.arePeaksFiltered = 0;


%Load all the contents of the structure.
IN = load([PathName,FileName], 'Results');

handles.Data =  IN.Results.Data;
%         handles.Data.fileName = FileName;
%         handles.Data.pathName = PathName;
Parameters = IN.Results.Parameters;
handles.Process = IN.Results.Process;
handles.Tracking = IN.Results.Tracking;
handles.isFitPSF = IN.Results.isFitPSF;
handles.PreAnalysis = IN.Results.PreAnalysis;
if isfield(IN.Results,'arePeaksFiltered')
    handles.arePeaksFiltered = IN.Results.arePeaksFiltered;
else
    handles.arePeaksFiltered = 0;
end
newFigTitle = [handles.figTitle,' - ', handles.Data.fileName];
    set(handles.figure1,'Name',newFigTitle);

if ~isfield(handles.Data,'imageStack')
    try
        [handles.Data.imageStack,nImages] = TIFread(fullfile(handles.Data.pathName,handles.Data.fileName));
    catch
        title_str = 'Could not open Image, Specify File';
        if ~ispc; menu(title_str,'OK'); end
        [handles.Data.fileName, handles.Data.pathName] = uigetfile('*.tif','Could not open Image, Specify File',handles.Data.pathName);
        if handles.Data.fileName == 0
            return
        end
        [handles.Data.imageStack,nImages] = TIFread(fullfile(handles.Data.pathName,handles.Data.fileName));
    end
    for i = 1:nImages
        handles.Process.filtStack(i).data = ...
            bpass(handles.Data.imageStack(i).data,Parameters.Tracking(1), Parameters.Tracking(2));
    end
    
end

% Disable some of the controls
% [They will be re-enabled if the variables are found within the input file]

% Disable the otpions to visualize hand checked tracks
set(handles.TrackPopUp, 'Value',1);
set(handles.TrackPopUp, 'Enable', 'off');

% Disable the options to visualize filtered images
set(handles.imagePopup, 'Value',1);
set(handles.imagePopup, 'Enable', 'off');


% Disable the options to visualize localized particles
set(handles.showParticles, 'Value', 0);
set(handles.showParticles, 'Enable', 'off');
set(handles.SpotTrainMenu,'Enable','off');
set(handles.ParticlePopup, 'Enable','off');
set(handles.ParticlePopup, 'Value',1);
% Disable the options to visualize the tracks
set(handles.showTracks, 'Value', 0);
set(handles.showTracks, 'Enable', 'off');

%Enable filter button & roiButton
set(handles.filterButton,'Enable','on');
set(handles.roiButton,'Enable','on');
set(handles.LoadROIfromFile,'Enable','on');
set(handles.lpEdit,'Enable','on');
set(handles.hpEdit,'Enable','on');
if isfield(handles.Process, 'RefImage')
    set(handles.RemRefImage,'Enable','on');
end
%Enable File menu functions
set(handles.SaveMat,'Enable','on');
set(handles.SaveToDatabase,'Enable','on');

% set(handles.SaveMatNoImage,'Enable','on');
set(handles.ExportToWorkSpace,'Enable','on');
set(handles.ExportParamsMenu,'Enable','on');
set(handles.LoadFiltImageMenu,'Enable','on');

%Enable Tool Menu functions
set(handles.TrackDim_menu,'Enable','on');
set(handles.TrackIntPlotMenu,'Enable','on');
set(handles.Gmask_tracks,'Enable','on');

set(handles.ImportMMorphROIs,'Enable','on');
set(handles.ImportImageJROIs,'Enable','on');


% reset current index.
handles.Current = [];
handles.Current.Ix = 1;

% Select current image and set colormap limits.
handles.Current.Image = handles.Data.imageStack(handles.Current.Ix).data;
MaxBrightness = zeros(handles.Data.nImages,1);
MinBrightness = zeros(handles.Data.nImages,1);
for i = 1:handles.Data.nImages
    MaxBrightness(i) = max(handles.Data.imageStack(i).data(:));
    MinBrightness(i) = min(handles.Data.imageStack(i).data(:));
end
handles.Data.MaxBrightnessStack = 2*max(MaxBrightness); %give a 100% buffer above the maximum
handles.Data.clims = [min(MinBrightness),max(MaxBrightness)];
handles.Current.clims = handles.Data.clims;
set(handles.BlackValEdit,'String',num2str(handles.Current.clims(1)));
set(handles.BlackValSlider,'Min',0,'Max',(2^16 -1));
set(handles.BlackValSlider,'Value',handles.Current.clims(1));
set(handles.BlackValSlider,'SliderStep',[1/(2^16-2),10/(2^16-2)]);

set(handles.WhiteValEdit,'String',num2str(handles.Current.clims(2)));
set(handles.WhiteValSlider,'Min',0,'Max',(2^16 -1));
set(handles.WhiteValSlider,'Value',handles.Current.clims(2));
set(handles.WhiteValSlider,'SliderStep',[1/(2^16-2),10/(2^16-2)]);
% Display current Image

colormap(gray);
set(handles.axes1,'NextPlot','replace');
imagesc(handles.Current.Image, handles.Current.clims);
axis image;
set(handles.axes1, 'XTickLabel',[]);
set(handles.axes1, 'YTickLabel',[]);
impixelinfo;

% Enable the image slider
if handles.Data.nImages > 1
    % Set Minimum of image slider
    set(handles.imageSlider,'Min', handles.Current.Ix);
    % Set Maximum of image slider
    set(handles.imageSlider,'Max', handles.Data.nImages);
    % Set Value of image slider
    set(handles.imageSlider,'Value', handles.Current.Ix);
    % Set Step of image slider
    set(handles.imageSlider, 'SliderStep', [1/(handles.Data.nImages-1)...
        1/(handles.Data.nImages-1)]);
    % Set Image counter
    set(handles.imageCounter, 'String', ['Image ', ...kButton,'Enable','off');
        num2str(handles.Current.Ix),'/',num2str(handles.Data.nImages)]);
end


% Check if there is the filtered stack
if isfield(handles.Process, 'filterStack')
    % Enable the options to visualize filtered images
    set(handles.imagePopup, 'Value',1);
    set(handles.imagePopup, 'Enable', 'on');
    set(handles.thresholdEdit,'Enable','on');
    set(handles.windowEdit,'Enable','on');
    set(handles.fitPSF,'Enable','on');
    if ~isfield(handles.Process,'filterType')
        handles.Process.filterType = 1;
    end
    set(handles.filterTypePopup,'Value',handles.Process.filterType);
    set(handles.filterTypePopup,'Enable','on');
    set(handles.findpeakButton,'Enable','on');
    set(handles.DetectThreshScan,'Enable','on');
    handles.Process.clims = [min(min(handles.Process.filterStack(handles.Current.Ix).data)) ...
        max(max(handles.Process.filterStack(handles.Current.Ix).data))];
    set(handles.SaveFilterMenu,'Enable','on');
    MaxBrightness = zeros(handles.Data.nImages,1);
    for i = 1:handles.Data.nImages
        MaxBrightness(i) = max(handles.Process.filterStack(i).data(:));
    end
    handles.Process.MaxBrightnessStack = 2*max(MaxBrightness); %give a 100% buffer above the maximum
end
%Check if there is ROI data
if isfield(handles.Process,'ROIpos')
    nROIs = length(handles.Process.ROIpos);

    set(handles.ROIList,'String',handles.Process.ROIlabel);
    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);
    set(handles.ROIList,'Value',1);
    set(handles.roiRemovePush,'Enable','on');
    set(handles.roiNamePush,'Enable','on');
    set(handles.CopyROI,'Enable','on');
    set(handles.StandardROIbutton,'Enable','on');
    set(handles.ChangeROIClass,'Enable','on');
    set(handles.ROIareas2clip_menu,'Enable','on');
    if ~isfield(handles.Process,'ROIClass')
        handles.Process.ROIClass = [];
    end
    %Reset the Classification display

    if ~isempty(handles.Process.ROIClass) && iscell(handles.Process.ROIClass{1,:}(1))
        set(handles.ROIClassCur_text,'String',handles.Process.ROIClass{1,:});
    else
        set(handles.ROIClassCur_text,'String','Not Defined');
    end
else
    set(handles.ROIClassCur_text,'String','');


end

if ~isfield(handles.Process,'ROIarea_px')
    for i = 1:size(handles.Process.ROIimage,1)
        for j = 1:size(handles.Process.ROIimage,2)
            handles.Process.ROIarea_px(i,j) = sum(sum(handles.Process.ROIimage{i,j}));
        end
    end

end

px_len = handles.Parameters.Acquisition.pixelSize;
px_area = px_len.^2;

ROIarea_um = px_area.*handles.Process.ROIarea_px(1,1);
str = sprintf('%3.2d pixels, %3.1f sq. um', handles.Process.ROIarea_px(1,1),ROIarea_um);

set(handles.ROIareaField,'String', str);

% Check if there is the data about the particles;
if isfield(handles.Tracking, 'Centroids')
    % Check if there particles are fit with gaussians
    set(handles.PixelTcourse,'Enable','on');
    if isfield(handles.Tracking, 'Particles')
        if handles.arePeaksFiltered == 1
            set(handles.ParticlePopup,'Enable','on');
            set(handles.ParticlePopup,'Value',1);
        end
        Centroids =  handles.Tracking.Particles;
        plotParticle(Centroids,handles.Current.Ix,handles.isFitPSF);
        set(handles.TrackingMethodPopup,'Enable','on');
        set(handles.TrackingMethodPopup,'Value',1);
        set(handles.SpotTrainMenu,'Enable','on');
    else

        Centroids =  handles.Tracking.Centroids;
        plotParticle(Centroids,handles.Current.Ix,handles.isFitPSF);
        set(handles.TrackingMethodPopup,'Enable','off');
        set(handles.TrackingMethodPopup,'Value',1);
    end

    set(handles.showParticles, 'Value', 1);
    set(handles.showParticles, 'Enable','on');

    set(handles.jumpEdit,'Enable','on');

    set(handles.shTrackEdit,'Enable','on');
    set(handles.gapsCheck,'Enable','on');
    set(handles.trackButton,'Enable','on');
    set(handles.fitPSF,'Value',handles.isFitPSF);
    set(handles.TrackingMethodPopup,'Enable','on');
else
    set(handles.PixelTcourse,'Enable','off');
end

% Check if there is information about tracks;
if isfield(handles.Tracking, 'Tracks')
    if isfield(handles.Tracking,'Method')
        set(handles.TrackingMethodPopup,'Value',handles.Tracking.Method);
    else
        set(handles.TrackingMethodPopup,'Value',1);
    end
    handles.Current.Tracks = handles.Tracking.Tracks;
    plotTracks(handles.Current.Tracks, handles.Current.Ix);
    set(handles.showTracks, 'Value', 1);
    set(handles.showTracks, 'Enable', 'on');
    set(handles.CheckTrackMenu,'Enable','on')
    set(handles.Track_Preprocess,'Enable','on');
    
end

if isfield(handles,'PreAnalysis')
    set(handles.HistD_Analysis,'Enable','on');
    set(handles.MSD_Analysis,'Enable','on');
    set(handles.AngleAnalysisButton,'Enable','on');
    set(handles.Bound_Analysis,'Enable','on');
    set(handles.ExportParamsMenu,'Enable','on');
    set(handles.AngleAnalysisButton,'Enable','on');
end

% Check if there are hand checked tracks
if isfield(handles.Tracking, 'CheckTracks')
    handles.Current.Tracks = handles.Tracking.CheckTracks;
    set(handles.TrackPopUp, 'Value',2);
    set(handles.TrackPopUp, 'Enable', 'on');
end


%store tracking parameters;
if isfield(Parameters, 'Tracking')
    handles.Parameters.Used.Tracking = Parameters.Tracking;
    set(handles.lpEdit, 'String', num2str(min(handles.Parameters.Used.Tracking(1:2))));
    set(handles.hpEdit, 'String', num2str(max(handles.Parameters.Used.Tracking(1:2))));
    set(handles.thresholdEdit, 'String', num2str(handles.Parameters.Used.Tracking(3)));
    set(handles.windowEdit, 'String', num2str(handles.Parameters.Used.Tracking(4)));
    if length(handles.Parameters.Used.Tracking) > 4
        set(handles.jumpEdit, 'String', num2str(handles.Parameters.Used.Tracking(5)));
        set(handles.gapsCheck, 'String', num2str(handles.Parameters.Used.Tracking(6)));
        set(handles.shTrackEdit, 'String', num2str(handles.Parameters.Used.Tracking(7)));
    end
end

% check if there are acquisition parameters.

if isfield(Parameters,'Acquisition')
    handles.Parameters.Acquisition = Parameters.Acquisition;
    set(handles.pixelSizeNM_edit,'String',num2str(handles.Parameters.Acquisition.pixelSize*1000));
    set(handles.frameTime_edit,'String',num2str(handles.Parameters.Acquisition.frameTime));
    if isfield(handles.Parameters.Acquisition,'NA')
        set(handles.NAedit,'String',num2str(handles.Parameters.Acquisition.NA));
    else
        handles.Parameters.Acquisition.NA = str2double(get(handles.NAedit,'String'));

    end
    if isfield(handles.Parameters.Acquisition,'EmWavelength')
        set(handles.lambda_nm_edit,'String',num2str(1000.*handles.Parameters.Acquisition.EmWavelength));
    else
        handles.Parameters.Acquisition.EmWavelength = str2double(get(handles.lambda_nm_edit,'String'))/1000;
    end
    if isfield(handles.Parameters.Acquisition,'exposureTime')
        set(handles.exposureTime_edit,'String',num2str(handles.Parameters.Acquisition.exposureTime));
    else
        handles.Parameters.Acquisition.exposureTime = str2double(get(handles.exposureTime_edit,'String'));
    end



    handles.Parameters.Used.Acquisition = Parameters.Acquisition;
end
%check if there is localization precision information
if isfield(handles.Tracking,'LocPrecision_px')
    pxSize = handles.Parameters.Acquisition.pixelSize;
    loc_prec_nm = handles.Tracking.LocPrecision_px(1).*pxSize.*1000;
    set(handles.locPrecisionText,'String',['Localization Precision: ', num2str(loc_prec_nm,4), ' nm']);

end

% check if there are checking parameters.

if isfield(Parameters, 'discardCheck')
    handles.Parameters.discardCheck = Parameters.discardCheck;
    handles.Parameters.Used.discardCheck = Parameters.discardCheck;
end

% check if there are analysis parameters.

if isfield(Parameters, 'Analysis')
    handles.Parameters.Analysis = Parameters.Analysis;
    handles.Parameters.Used.Analysis = Parameters.Analysis;
end

% check if there are parameters for the bound molecules.

if isfield(Parameters, 'Bound')
    handles.Parameters.Bound = Parameters.Bound;
    handles.Parameters.Used.Bound = Parameters.Bound;
end

set(handles.autoROImenu,'Enable','on');
set(handles.autoROIsLarge,'Enable','on');



set(handles.StatusText,'String','Loading Tracking data file...Done');
drawnow;


% Update handles structure
guidata(hObject, handles);


% --------------------------------------------------------------------
function SaveMat_Callback(hObject, eventdata, handles)
% hObject    handle to SaveMat (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Assign .mat file where variables will be saved.

if strcmp(handles.Data.pathName,'OMERO')
    answer = questdlg(['File will be saved to OMERO server, do you want to also save ' ...
        'a local copy'],'Save Local Version','Yes','No','Yes');
    if strcmp(answer,'Yes')
        savelocal_flag = 1;
        defName = fullfile(pwd, handles.Data.fileName);
        SearchStr = '(.*)\.\w*';
        defName = regexprep(defName, SearchStr, '$1');
        FilterSpec = {'*.mat'};
        [FileNameOut,PathNameOut] = uiputfile(FilterSpec,'Save Variables',defName);

    else
        savelocal_flag = 0;
    end
else
    savelocal_flag = 1;
    defName = [handles.Data.pathName, handles.Data.fileName];
    SearchStr = '(.*)\.\w*';
    defName = regexprep(defName, SearchStr, '$1');
    FilterSpec = {'*.mat'};
    [FileNameOut,PathNameOut] = uiputfile(FilterSpec,'Save Variables',defName);
    
end

if savelocal_flag == 1
    if FileNameOut ~=0
        if ~strcmp(FileNameOut(end-3:end),'.mat')
            FileNameOut = [FileNameOut,'.mat'];
        end
        tic
        set(handles.StatusText,'String','Saving MAT file...');
        drawnow;
        Version = 1.0;
        
        if ~isempty(handles.Process.ROIClass) && iscell(handles.Process.ROIClass{1,:})
            splitClassStr = questdlg('Do you want to save seperate files for each class?','Save Class-specific','Yes','No','No');
            if strcmp(splitClassStr,'Yes')
                splitClass = 1;
            else
                splitClass = 0;
            end
        else
            splitClass = 0;
        end

        if splitClass == 0
            Results.Data = handles.Data;
            Results.Parameters = handles.Parameters.Used;
            Results.Process = handles.Process;
            Results.Tracking = handles.Tracking;
            Results.Analysis = handles.Analysis;
            if isfield(handles,'PreAnalysis')
                Results.PreAnalysis = handles.PreAnalysis;
            end
            Results.isFitPSF = handles.isFitPSF;
            Results.arePeaksFiltered = handles.arePeaksFiltered;
            save([PathNameOut, FileNameOut], 'Version','Results', '-v7.3');
        else
            %determine the unique class names
            ROIsinClass = cell(length(handles.Process.AllROIClasses),1);

            for i = 1:length(handles.Process.AllROIClasses)
                for j = 1:length(handles.Process.ROIClass)
                    if strcmp(handles.Process.AllROIClasses{i,:},handles.Process.ROIClass{j,:})
                        ROIsinClass{i,:} = [ROIsinClass{i,:}; j];
                    end
                end
            end
            for i = 1:length(ROIsinClass)
                Results.Process.ROIClass = cell(length(ROIsinClass{i,:}),1);
                Results.Process.ROIlabel = cell(length(ROIsinClass{i,:}),1);
                Results.Process.ROIpos = cell(length(ROIsinClass{i,:}),1);
                Results.Process.ROIimage = cell(length(ROIsinClass{i,:}),1);
                Results.Process.ROIarea_px = zeros(length(ROIsinClass{i,:}),1);
                %set up the variables to save for each class
                if iscell(handles.Process.AllROIClasses{i,:})
                    ClassName = handles.Process.AllROIClasses{i,:}{1};
                else
                    ClassName = handles.Process.AllROIClasses{i,:};
                end
                %alter the save name to include the class name
                FnameOut = [FileNameOut(1:end-4),'_',ClassName,'.mat'];

                %copy the data & parameters
                Results.Data = handles.Data;
                Results.Parameters = handles.Parameters.Used;
                Results.Process.AllROIClasses{1,:} = ClassName;
                Results.isFitPSF = handles.isFitPSF;
                Results.arePeaksFiltered = handles.arePeaksFiltered;
                if isfield(handles.Process,'autoROIparamUsed')
                    Results.Process.autoROIparamUsed = handles.Process.autoROIparamUsed;
                end
                Results.Process.filterStack = handles.Process.filterStack;
                Results.Process.filterType = handles.Process.filterType;
                Results.Process.clims = handles.Process.clims;
                Results.Process.MaxBrightnessStack = handles.Process.MaxBrightnessStack;

                %copy the general Tracking varibles
                Results.Tracking.Method = handles.Tracking.Method;
                % Results.Tracking.Peaks = handles.Tracking.Peaks;

                Centroids = [];
                Tracks = [];
                if isfield(handles.Tracking,'Particles')
                    Particles = [];
                    Results.Tracking.TrackedFiltParticles = handles.Tracking.TrackedFiltParticles;
                end
                %copy the general PreAnalysis variables
                if isfield(handles,'PreAnalysis')
                    Results.PreAnalysis.IntensityHist = handles.PreAnalysis.IntensityHist;
                    Results.PreAnalysis.NParticles = handles.PreAnalysis.NParticles(:,1);

                    Tracks_um = [];
                end

                for j = 1:length(ROIsinClass{i,:})
                    %Get Process variables for the current class
                    Results.Process.ROIClass{j,:} = ClassName;
                    Results.Process.ROIlabel{j,:} = handles.Process.ROIlabel{ROIsinClass{i,:}(j),:};
                    Results.Process.ROIpos{j,:} = handles.Process.ROIpos{ROIsinClass{i,:}(j),:};
                    Results.Process.ROIimage{j,:} = handles.Process.ROIimage{ROIsinClass{i,:}(j),:};
                    Results.Process.ROIarea_px(j,:) = handles.Process.ROIarea_px(ROIsinClass{i,:}(j),:);

                    %Get Tracking variables for the current class
                    Centroids = [Centroids; handles.Tracking.Centroids(handles.Tracking.Centroids(:,7) == ROIsinClass{i,:}(j),:)];
                    Tracks = [Tracks; handles.Tracking.Tracks(handles.Tracking.Tracks(:,5) == ROIsinClass{i,:}(j),:)];
                    if isfield(handles.Tracking,'Particles')
                        Particles = [Particles; handles.Tracking.Particles(handles.Tracking.Particles(:,13) == ROIsinClass{i,:}(j),:)];
                    end

                    %Get the PreAnalysis variables for the current class
                    if isfield(handles,'PreAnalysis')
                        Tracks_um = [Tracks_um; handles.PreAnalysis.Tracks_um(handles.PreAnalysis.Tracks_um(:,5) == ROIsinClass{i,:}(j),:)];
                        Results.PreAnalysis.NParticles = [Results.PreAnalysis.NParticles, handles.PreAnalysis.NParticles(:,ROIsinClass{i,:}(j)+1)];
                    end

                end
                Results.Tracking.Centroids = Centroids;
                Results.Tracking.Tracks = Tracks;
                if isfield(handles.Tracking,'Particles')
                    Results.Tracking.Particles = Particles;
                end

                if isfield(handles,'PreAnalysis')
                    Results.PreAnalysis.Tracks_um = Tracks_um;
                end
                %save the file
                save([PathNameOut, FnameOut], 'Version','Results', '-v7.3');

            end
        end

        set(handles.StatusText,'String','Saving MAT file...Done');
        drawnow;
    else
        set(handles.StatusText,'String','Saving MAT file...Aborted');

        drawnow;
        return;
    end
end

if strcmp(handles.Data.pathName,'OMERO')
    tic
    set(handles.StatusText,'String','Saving MAT file...');
    drawnow
    mkdir([pwd,filesep,'OMERO_temp_save']);

    tmpsave_file = fullfile([pwd,filesep,'OMERO_temp_save'],[handles.Data.fileName(1:end-4),'_tracking.mat']);

    Version = 1.0;

    Results.Data.fileName = handles.Data.fileName;
    Results.Data.pathName = handles.Data.pathName;
    Results.Data.nImages = handles.Data.nImages;
    Results.Data.clims = handles.Data.clims;
    %OMERO-specific parameters
   

    Results.Data = handles.Data;
    Results.Parameters = handles.Parameters.Used;
    Results.Process = handles.Process;
    Results.Tracking = handles.Tracking;
    Results.Analysis = handles.Analysis;
    if isfield(handles,'PreAnalysis')
        Results.PreAnalysis = handles.PreAnalysis;
    end
    Results.isFitPSF = handles.isFitPSF;
    Results.arePeaksFiltered = handles.arePeaksFiltered;
    Results.Data.OMERO_ProjectID = getappdata(0,'OMEROProjectID');
    Results.Data.OMERO_DatasetID  = getappdata(0,'OMERODatasetID');
    Results.Data.OMERO_ImageID = getappdata(0,'OMEROImageID');
    Results.Data.OMERO_ChannelN = getappdata(0,'OMEROChannelSelect');


    save(tmpsave_file, 'Version','Results', '-v7.3');

    %start a session with the last used OMERO server
    OMEROserverIP = getappdata(0,'OMEROserverIP');
    OMEROserverPort = getappdata(0,'OMEROserverPort');
    OMEROuser = getappdata(0,'OMEROuser');
    OMEROpwd = getappdata(0,'OMEROpwd');

    client = loadOmero(OMEROserverIP,OMEROserverPort);
    session = client.createSession(OMEROuser,OMEROpwd);

    fa = writeFileAnnotation(session,tmpsave_file);
    linkAnnotation(session,fa,'image',Results.Data.OMERO_ImageID);

    client.closeSession();
    clear session;
    clear client;

    rmdir([pwd,filesep,'OMERO_temp_save'],'s');
    set(handles.StatusText,'String','Saving MAT file...Done');
    t_save = toc;
    drawnow;
end



% --------------------------------------------------------------------
function ExportToWorkSpace_Callback(hObject, eventdata, handles)
% hObject    handle to ExportToWorkSpace (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

assignin('base','AA_Centroids',handles.Tracking.Centroids);
if handles.isFitPSF % if particle position has been evaluated via PSF fitting
    assignin('base','AA_Particles',handles.Tracking.Particles);
end

assignin('base','BB_pxTracks',handles.Tracking.Tracks);
assignin('base','BB_Tracking_Parameters', handles.Parameters.Used.Tracking);
assignin('base','Stack', handles.Data.imageStack);
if isfield(handles.Tracking,'CheckTracks')
    assignin('base','BB_pxTr_Edit', handles.Tracking.CheckTracks);
end


% --------------------------------------------------------------------
function FileMenu_Callback(hObject, eventdata, handles)
% hObject    handle to FileMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --- Executes on selection change in TrackPopUp.
function TrackPopUp_Callback(hObject, eventdata, handles)
% hObject    handle to TrackPopUp (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns TrackPopUp contents as cell array
%        contents{get(hObject,'Value')} returns selected item from TrackPopUp

whatToDraw = get(hObject, 'Value');
% Image the selected image
switch whatToDraw
    case 1
        handles.Current.Tracks = handles.Tracking.Tracks;
        plotTracks(handles.Current.Tracks,handles.Current.Ix);
    case 2
        handles.Current.Tracks = handles.Tracking.CheckTracks;
        plotTracks(handles.Current.Tracks,handles.Current.Ix);

        %         axis image;
end

% Update handles structure
guidata(hObject, handles);



% --- Executes during object creation, after setting all properties.
function TrackPopUp_CreateFcn(hObject, eventdata, handles)
% hObject    handle to TrackPopUp (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --------------------------------------------------------------------
function SetBoundPar_Callback(hObject, eventdata, handles)
% hObject    handle to SetBoundPar (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

QT_location = getQuantiTrackLoc();
paramTab = 4; %Opens with Bound tab
profileEditor_gui = QuantiTrack_SetParams_App(handles.figure1, handles.Profiles,...
    handles.curProfileID,QT_location, paramTab, get(gcf,'Position'));

waitfor(profileEditor_gui);

%Retrieve the preprocessing results
OUTvars = getappdata(handles.figure1,'QuantiTrackParamEditorVals');
if ~isempty(OUTvars)
    handles.Profiles = OUTvars{1};
    handles.curProfileID = OUTvars{2};
    
    handles = setParamValues(handles);
end

% Update handles structure
guidata(hObject, handles);


% --- Executes on button press in Track_Preprocess.
function Track_Preprocess_Callback(hObject, eventdata, handles)
% hObject    handle to Track_Preprocess (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get Tracks and send them to the preprocess GUI
handles.Analysis = [];
handles.Parameters.Used.Acquisition = handles.Parameters.Acquisition;
if ~isfield(handles.Tracking,'Tracks')
    errordlg('You need to track the molecules first!','Error')

else
    set(handles.StatusText,'String','Pre-processing Tracks...');
    drawnow;
    if isfield(handles.Tracking, 'CheckTracks')
        answer = questdlg('Do you want to analyze the hand-checked tracks');
        switch answer
            case 'Yes'
                if ~isempty(handles.Tracking.TrackDim)
                    whichTracks = questdlg('Do you want to process the track points, or dimensions?','What to Process','Points','Dimensions','Dimensions');
                else
                    whichTracks = 'Points';
                end
                if strcmp(whichTracks,'Points')
                    Tracks = handles.Tracking.CheckTracks;
                else
                    Tracks = handles.Tracking.TrackDim;
                end
                if isfield (handles.Tracking, 'CheckParticles')
                    Particles = handles.Tracking.CheckParticles;
                else
                    if handles.isFitPSF
                        if isfield(handles.Tracking,'TrackedFiltParticles') && handles.Tracking.TrackedFiltParticles == 1
                            Particles = handles.Tracking.filtParticles;
                        else
                            Particles = handles.Tracking.Particles;
                        end
                    else
                        Particles = handles.Tracking.Centroids;
                    end
                end
                if isfield(handles.Tracking,'TracksROI')
                    TracksROIs = handles.Tracking.TracksROI;
                else
                    TracksROIs = [];
                end
            case 'No'
                Tracks = handles.Tracking.Tracks;
                if handles.isFitPSF
                    if isfield(handles.Tracking,'TrackedFiltParticles') && handles.Tracking.TrackedFiltParticles == 1
                        Particles = handles.Tracking.filtParticles;
                    else
                        Particles = handles.Tracking.Particles;
                    end
                else
                    Particles = handles.Tracking.Centroids;
                end
                if isfield(handles.Tracking,'TracksROI')
                    TracksROIs = handles.Tracking.TracksROI;
                else
                    TracksROIs = [];
                end
        end
    else
        Tracks = handles.Tracking.Tracks;
        if handles.isFitPSF
            if isfield(handles.Tracking,'TrackedFiltParticles') && handles.Tracking.TrackedFiltParticles == 1
                Particles = handles.Tracking.filtParticles;
            else
                Particles = handles.Tracking.Particles;
            end
        else
            Particles = handles.Tracking.Centroids;
        end
        if isfield(handles.Tracking,'TracksROI')
            TracksROIs = handles.Tracking.TracksROI;
        else
            TracksROIs = [];
        end
    end

    pixelSize = handles.Parameters.Acquisition.pixelSize;
    objNA = handles.Parameters.Acquisition.NA;
    lambda =handles.Parameters.Acquisition.EmWavelength;
    frameTime = handles.Parameters.Acquisition.frameTime;

    fileName = [handles.Data.pathName,handles.Data.fileName];
    maxJump = handles.Parameters.Used.Tracking(5);

    if handles.isFitPSF
        preProc_gui = preProcess_App(Tracks,handles.Data.imageStack, ...
            handles.Process.filterStack, Particles,pixelSize,handles.Data.nImages, fileName, ...
            handles.Process.ROIpos,objNA, lambda, frameTime,maxJump, handles.figure1, get(gcf,'Position'));
    else
        preProc_gui = preProcess_App(Tracks,handles.Data.imageStack,...
            handles.Process.filterStack, handles.Tracking.Centroids, pixelSize, handles.Data.nImages, fileName,...
            handles.Process.ROIpos,objNA, lambda,frameTime, maxJump, handles.figure1, get(gcf,'Position'));
    end
    waitfor(preProc_gui);
    
    %Retrieve the preprocessing results
    OUTvars = getappdata(handles.figure1,'QuantiTrackPrePro_out');
    Tracks_um = OUTvars{1};
    NParticles = OUTvars{2};
    NParticlesTracked = OUTvars{3};
    IntensityHist =  OUTvars{4};
    Particle_SNR = OUTvars{5};
    Track_JumpDist1 = OUTvars{6};
    Track_nextNearestD = OUTvars{7};
    
    %clear the preprocessing data stored by appdata
    setappdata(handles.figure1,'QuantiTrackPrePro_out',[]);



    handles.PreAnalysis.Tracks_um = Tracks_um;
    if ~isempty(TracksROIs)
        handles.PreAnalysis.TrackROIs_um = Tracks_um;
        handles.PreAnalysis.TrackROIs_um(:,1:2) = TracksROIs(:,1:2).*pixelSize;
    end
    %Enable analysis buttons
    set(handles.HistD_Analysis,'Enable','on');
    set(handles.MSD_Analysis,'Enable','on');
    set(handles.AngleAnalysisButton,'Enable','on');
    set(handles.Bound_Analysis,'Enable','on');

    handles.PreAnalysis.NParticles = NParticles;
    handles.PreAnalysis.NParticlesTracked = NParticlesTracked;
    handles.PreAnalysis.IntensityHist = IntensityHist;
    handles.PreAnalysis.Particle_SNR = Particle_SNR;
    handles.PreAnalysis.Track_JumpDist1 = Track_JumpDist1;
    handles.PreAnalysis.Track_nextNearestD = Track_nextNearestD;
    if isfield(handles.Tracking,'Particles')
        set(handles.SaveToDatabase,'Enable','on');
    else
        set(handles.SaveToDatabase,'Enable','off');
    end
    set(handles.SaveMat,'Enable','on');
    set(handles.ExportToWorkSpace,'Enable','on');
    set(handles.StatusText,'String','Pre-processing Tracks...Done');
    drawnow;
    set(handles.TrackIntPlotMenu,'Enable','on')
end

% Update handles structure
guidata(hObject, handles);


% --- Executes on button press in HistD_Analysis.
function HistD_Analysis_Callback(hObject, eventdata, handles)
% hObject    handle to HistD_Analysis (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

if isempty(handles.PreAnalysis)
    errordlg('You need to preprocess the tracks first!','Error!');
else
    Tracks_all = handles.PreAnalysis.Tracks_um;
    if isfield(handles.Process,'ROIpos')
        if length(handles.Process.ROIpos) > 1
            ROIanswer = questdlg('Analyze displacements in selected ROI or all?', 'ROI analysis','ROI','All','Cancel','ROI');
            switch ROIanswer
                case 'ROI'
                    ROIval = get(handles.ROIList,'Value');
                    ROInames = get(handles.ROIList,'String');
                    ROIname = ROInames{ROIval,:};

                    Tracks = Tracks_all(Tracks_all(:,5) == ROIval,:);
                case 'All'
                    ROIname = 'All';
                    Tracks = Tracks_all;
                    ROIval = 0;
                case 'Cancel'
                    return
            end
        else
            Tracks = Tracks_all;
            ROIname = '';
            ROIval = 1;
        end
    else
        Tracks = Tracks_all;
        ROIname = '';
        ROIval = -1;
    end
    handles.Parameters.Used.Analysis = handles.Parameters.Analysis;
    fileName = [handles.Data.pathName,handles.Data.fileName];

    Parameters = handles.Parameters.Analysis;
    FrameTime =  handles.Parameters.Acquisition.frameTime;
    MaxJump = handles.Parameters.Acquisition.pixelSize *...
        handles.Parameters.Used.Tracking(5);

    analyzeJump_GUI = AnalyzeJumpHistogramSingle_App(Tracks, Parameters, FrameTime, MaxJump, fileName, ROIname,get(gcf,'Position'));
    waitfor(analyzeJump_GUI);
    OUTvars = getappdata(0,'QuantiTrackJumpHist_out');
    HistD = OUTvars{1};
    HistD1Fit = OUTvars{2};
    HistD1Coefs = OUTvars{3};


    if ROIval == -1

        handles.Analysis.HistD = HistD;
        handles.Analysis.HistD1Fit = HistD1Fit;
        handles.Analysis.HistD1Coefs = HistD1Coefs;
    elseif ROIval == 0
        nROIs = length(handles.Process.ROIpos);
        if ~isfield(handles.Analysis,'HistD')
            handles.Analysis.HistD = cell(nROIs+1,1);
            handles.Analysis.HistD1Fit = cell(nROIs+1,1);
            handles.Analysis.HistD1Coefs = cell(nROIs+1,1);
        end
        handles.Analysis.HistD{nROIs+1,:} = HistD;
        handles.Analysis.HistD1Fit{nROIs+1,:} = HistD1Fit;
        handles.Analysis.HistD1Coefs{nROIs+1,:} = HistD1Coefs;
    else
        nROIs = length(handles.Process.ROIpos);
        if ~isfield(handles.Analysis,'HistD')
            handles.Analysis.HistD = cell(nROIs+1,1);
            handles.Analysis.HistD1Fit = cell(nROIs+1,1);
            handles.Analysis.HistD1Coefs = cell(nROIs+1,1);
        end
        handles.Analysis.HistD{ROIval,:} = HistD;
        handles.Analysis.HistD1Fit{ROIval,:} = HistD1Fit;
        handles.Analysis.HistD1Coefs{ROIval,:} = HistD1Coefs;
    end
end

% Update handles structure
guidata(hObject, handles);


% --- Executes on button press in MSD_Analysis.
function MSD_Analysis_Callback(hObject, eventdata, handles)
% hObject    handle to MSD_Analysis (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

Tracks_orig = handles.PreAnalysis.Tracks_um;
frameTime = handles.Parameters.Acquisition.frameTime;
fileName = fullfile(handles.Data.pathName,handles.Data.fileName);

Tracks_orig(:,3) = (Tracks_orig(:,3) - 1).*frameTime;

%Organize Tracks into a cell array
trkIDs = unique(Tracks_orig(:,4));
nTracks = length(trkIDs);
Tracks = cell(nTracks,1);

for i = 1:nTracks
    curTrk = Tracks_orig(Tracks_orig(:,4) == trkIDs(i),:);
    Tracks{i} = [curTrk(:,3) curTrk(:,1) curTrk(:,2)];
end
MSD_Analysis_App(Tracks,[],2,frameTime,fileName,get(gcf,'Position'));



% --- Executes on button press in Bound_Analysis.
function Bound_Analysis_Callback(hObject, eventdata, handles)
% hObject    handle to Bound_Analysis (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

if isempty(handles.PreAnalysis)
    errordlg('You need to preprocess the tracks first!','Error!');
    return
end
Tracks_all = handles.PreAnalysis.Tracks_um;
if isfield(handles.Process,'ROIpos')
    if length(handles.Process.ROIpos) > 1
        ROIanswer = questdlg('Analyze displacements in selected ROI or all?', 'ROI analysis','ROI','All','Cancel','ROI');
        switch ROIanswer
            case 'ROI'
                ROIval = get(handles.ROIList,'Value');
                ROInames = get(handles.ROIList,'String');
                ROIname = ROInames{ROIval,:};

                Tracks = Tracks_all(Tracks_all(:,5) == ROIval,:);
                NParticles = [handles.PreAnalysis.NParticles(:,1) handles.PreAnalysis.NParticles(:,ROIval+1)];
            case 'All'
                ROIname = 'All';
                Tracks = Tracks_all;
                ROIval = 0;
                NParticles = [handles.PreAnalysis.NParticles(:,1) sum(handles.PreAnalysis.NParticles(:,2:end),2)];
            case 'Cancel'
                return
        end
    else
        Tracks = Tracks_all;
        ROIname = '';
        ROIval = 1;
        NParticles = [handles.PreAnalysis.NParticles(:,1) sum(handles.PreAnalysis.NParticles(:,2:end),2)];
    end
else
    Tracks = Tracks_all;
    ROIname = '';
    ROIval = -1;
    NParticles = [handles.PreAnalysis.NParticles(:,1) sum(handles.PreAnalysis.NParticles(:,2:end),2)];
end
fileName = [handles.Data.pathName,handles.Data.fileName];
handles.Parameters.Used.Bound = handles.Parameters.Bound;

Parameters = handles.Parameters.Bound;
FrameTime =  handles.Parameters.Acquisition.frameTime;

nImages = handles.Data.nImages;

boundAnal_gui = BoundMolSingle_App(Tracks, Parameters, FrameTime, NParticles,nImages,fileName,ROIname,get(gcf,'Position'));
waitfor(boundAnal_gui);
OUTvars = getappdata(0,'QuantiTrackBoundMol_out');
BoundF = OUTvars{1};
ResTimeH = OUTvars{2};
BoundTracks = OUTvars{3};

if ROIval == -1

    handles.Analysis.BoundF = BoundF;
    handles.Analysis.ResTimeH = ResTimeH;
    handles.Analysis.BoundTracks = BoundTracks;
elseif ROIval == 0
    nROIs = length(handles.Process.ROIpos);
    if ~isfield(handles.Analysis,'BoundF')
        handles.Analysis.BoundF = cell(nROIs+1,1);
        handles.Analysis.ResTimeH = cell(nROIs+1,1);
        handles.Analysis.BoundTracks = cell(nROIs+1,1);
    end
    handles.Analysis.BoundF{nROIs+1,:} = BoundF;
    handles.Analysis.ResTimeH{nROIs+1,:} = ResTimeH;
    handles.Analysis.BoundTracks{nROIs+1,:} = BoundTracks;

else
    nROIs = length(handles.Process.ROIpos);
    if ~isfield(handles.Analysis,'BoundF')
        handles.Analysis.BoundF = cell(nROIs+1,1);
        handles.Analysis.ResTimeH = cell(nROIs+1,1);
        handles.Analysis.BoundTracks = cell(nROIs+1,1);
    end
    handles.Analysis.BoundF{ROIval,:} = BoundF;
    handles.Analysis.ResTimeH{ROIval,:} = ResTimeH;
    handles.Analysis.BoundTracks{ROIval,:} = BoundTracks;

end



% Update handles structure
guidata(hObject, handles);




% --- Executes on button press in Export_Params.
function Export_Params_Callback(hObject, eventdata, handles)
% hObject    handle to Export_Params (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Create a Vector with the analysis Params and export it to clipboard

% Copy Tracking Parameters
if ~isfield (handles.Parameters.Used, 'Tracking')
    errordlg('You need to track your data first!');
    return
end
Params = handles.Parameters.Used.Tracking;

if isfield (handles,'isFitPSF')
    Params(8) = handles.isFitPSF;
end

% Copy Check parameters
if isfield (handles.Parameters.Used, 'discardCheck')
    Params(9) = handles.Parameters.Used.discardCheck;
end

% Copy Acquisition parameters
if isfield (handles.Parameters.Used,'Acquisition')
    Params(10:13) = [handles.Parameters.Used.Acquisition.pixelSize,...
        handles.Parameters.Used.Acquisition.frameTime, ...
        handles.Parameters.Used.Acquisition.NA, ...
        handles.Parameters.Used.Acquisition.EmWavelength];
end

% Copy Analysis Parameters
if isfield (handles.Parameters.Used,'Analysis')
    Params(14:16) = [handles.Parameters.Used.Analysis.JHistBinSize,...
        handles.Parameters.Used.Analysis.JHistMaxFrameN,...
        handles.Parameters.Used.Analysis.MSD_fit_Threshold];
end

% Copy Analysis Parameters
if isfield (handles.Parameters.Used,'Bound')
    Params(17:19) = [handles.Parameters.Used.Bound.ThreshL...
        handles.Parameters.Used.Bound.ThreshH,...
        handles.Parameters.Used.Bound.minBoundFrames];
end

num2clip(Params);
msgbox('The parameters have been copied to the clipboard');


% --------------------------------------------------------------------
function MoreAnalysis_Callback(hObject, eventdata, handles)
% hObject    handle to MoreAnalysis (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --------------------------------------------------------------------
function Tracks_Col_Callback(hObject, eventdata, handles)
% hObject    handle to Tracks_Col (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


if ~isfield(handles.Tracking,'Tracks')
    errordlg('You need to track the molecules first!','Error')
    return;
end

if isfield(handles.Tracking, 'CheckTracks')
    answer = questdlg('Do you want to analyze the hand-checked tracks');
    switch answer
        case 'Yes'
            Tracks = handles.Tracking.CheckTracks;
        case 'No'
            Tracks = handles.Tracking.Tracks;
    end
end


if isstruct(handles.Analysis) && isfield(handles.Analysis,'BoundTracks')
    answer = questdlg('Do you want to analyze the track segments identified as bound?');
    switch answer
        case 'Yes'
            pixelSize = handles.Parameters.Used.Acquisition.pixelSize;
            Tracks = handles.Analysis.BoundTracks;
            Tracks(:,1:2)=Tracks(:,1:2)/pixelSize;
    end
end




frameTime = handles.Parameters.Acquisition.frameTime;
pixelSize = handles.Parameters.Acquisition.pixelSize;
PathName = handles.Data.pathName;

ColocalizeTracksGUI(Tracks, pixelSize, frameTime, PathName);


% --------------------------------------------------------------------
function JDH_Merge_Callback(hObject, eventdata, handles)
% hObject    handle to JDH_Merge (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% Select multiple Files to open;
trackSaveDir = handles.Profiles(handles.curProfileID).trackingSaveDir;

% if isfield(handles, 'Data')
title_str = 'Select Mat files for the analysis of the jump histogram';
if ~ispc; menu(title_str,'OK'); end
[FileNames,PathName] = uigetfile('.mat',...
    'Select Mat files for the analysis of the jump histogram',...
    trackSaveDir,'MultiSelect','on');
% else
%     [FileNames,PathName] = uigetfile('.mat',...
%         'Select Mat files for the analysis of the residence time',...
%         'MultiSelect','on');
% end
if ~iscell(FileNames)
    if FileNames == 0
        FileNames = [];
    end
end
if ~isempty(FileNames)
    if isfield(handles.Parameters, 'Used') && isfield(handles.Parameters.Used, 'Tracking')
        if isfield(handles.Parameters.Used,'Analysis')
            defPar(1) = handles.Parameters.Used.Analysis.JHistBinSize;
            defPar(2) = handles.Parameters.Used.Analysis.JHistMaxFrameN;
        else
            defPar(1) = handles.Parameters.Analysis.JHistBinSize;
            defPar(2) = handles.Parameters.Analysis.JHistMaxFrameN;
        end
        defPar(3) = handles.Parameters.Used.Tracking(5).*...
            handles.Parameters.Used.Acquisition.pixelSize;
        % defPar(4) = handles.Parameters.Used.Acquisition.frameTime;


    else
        defPar(1) = handles.Parameters.Analysis.JHistBinSize;
        defPar(2) = handles.Parameters.Analysis.JHistMaxFrameN;
        defPar(3) = 12*handles.Parameters.Acquisition.pixelSize;
        % defPar(4) = handles.Parameters.Acquisition.frameTime;

    end

    % Get a dialog input to set the parameters;

    defaults = {num2str(defPar(1)), num2str(defPar(2)), ...
        num2str(defPar(3)),'0.0019','0.7','10'};

    prompt = {'Size of the histogram bin [um]',...
        'Number of timepoints for the histogram',...
        'Maximum distance [um]',...
        'Diffusion coefficient of bound molecules [um^2/s]',...
        'Z depth [um]', ...
        'Bootstrap samples'};

    dlgtitle = 'Displacement Histogram Parameters';
    AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);

    
    
    if ~isempty(AnalysisParam)
        fitSelect = questdlg('What type of Model do you want to use to fit the data?','Model Selection','Brownian Motion','Diffusion + Binding','2-cmp Diffusion + Binding','Diffusion + Binding');
        AnalysisParam{7} = fitSelect;
        AnalyzeJumpHistogram_App(PathName,FileNames, AnalysisParam,handles.useParallel, get(gcf,'Position'));
    end
    
end


% --- Executes on selection change in ROIList.
function ROIList_Callback(hObject, eventdata, handles)
% hObject    handle to ROIList (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns ROIList contents as cell array
%        contents{get(hObject,'Value')} returns selected item from ROIList
curSel = get(hObject,'Value');
if size(handles.Process.ROIpos,2) > 1
    ROI = handles.Process.ROIpos(:,handles.Current.Ix);
else
    ROI = handles.Process.ROIpos(:,1);
end
plotROI(ROI,handles.axes1,curSel);
if ~isempty(handles.Process.ROIClass) 
    if ~isempty(handles.Process.ROIClass{curSel,:}) && iscell(handles.Process.ROIClass{curSel,:})
        set(handles.ROIClassCur_text,'String',handles.Process.ROIClass{curSel,:});
    else
        set(handles.ROIClassCur_text,'String','Not Defined');
    end
else
    set(handles.ROIClassCur_text,'String','Not Defined');
end

if size(handles.Process.ROIpos,2) > 1
    ROIarea_px = handles.Process.ROIarea_px(curSel,handles.Current.Ix);
else
    ROIarea_px = handles.Process.ROIarea_px(curSel);
end


px_len = handles.Parameters.Acquisition.pixelSize;
px_area = px_len.^2;

ROIarea_um = px_area.*ROIarea_px;
str = sprintf('%3.2d pixels, %3.1f sq. um', ROIarea_px,ROIarea_um);

set(handles.ROIareaField,'String', str);


% --- Executes during object creation, after setting all properties.
function ROIList_CreateFcn(hObject, eventdata, handles)
% hObject    handle to ROIList (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: listbox controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in roiRemovePush.
function roiRemovePush_Callback(hObject, eventdata, handles)
% hObject    handle to roiRemovePush (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% answer = questdlg('Do you want to delete the selected ROI?','Delete ROI','Yes','No','No');
answer = 'Yes';
switch answer
    case 'Yes'
        ROI_selected = get(handles.ROIList,'Value');
        %Check if tracking data exists
        if isfield(handles,'Tracking')
            ROI_nest_mat = roiNest(handles.Process.ROIimage);
            if max(ROI_nest_mat(:,ROI_selected)) == 1 && (isfield(handles.Tracking,'Centroids') || isfield(handles.Tracking,'Particles'))
                reassignPartAns = questdlg('ROI contains Particles, Should they be reassigned to the enclosing ROI or Deleted?', ...
                    'Particles in ROI','Reassign','Delete','Cancel','Reassign');
                switch reassignPartAns
                    case 'Reassign'
                        newROI_ind = find(ROI_nest_mat(:,ROI_selected) == 1,1);
                        if isfield(handles.Tracking,'Centroids')
                            Centroids = handles.Tracking.Centroids;
                            Centroids(Centroids(:,7) == ROI_selected, 7) = newROI_ind;
                            Centroids(Centroids(:,7) > ROI_selected,7) = Centroids(Centroids(:,7) > ROI_selected,7) - 1;
                            Centroids = sortrows(Centroids,[6 7]);
                            handles.Tracking.Centroids = Centroids;
                        end

                        if isfield(handles.Tracking,'Particles')
                            Particles = handles.Tracking.Particles;
                            Particles(Particles(:,13) == ROI_selected,13) = newROI_ind;
                            Particles(Particles(:,13) > ROI_selected,13) = Particles(Particles(:,13) > ROI_selected,13) - 1;
                            Particles = sortrows(Particles,[6 13]);
                            handles.Tracking.Particles = Particles;
                        end

                        if isfield(handles.Tracking,'Tracks')
                            Tracks = handles.Tracking.Tracks;
                            Tracks(Tracks(:,5) == ROI_selected,5) = newROI_ind;
                            Tracks(Tracks(:,5) > ROI_selected, 5) = Tracks(Tracks(:,5) > ROI_selected, 5) - 1;
                            handles.Tracking.Tracks = Tracks;

                        end
                        if isfield(handles.Tracking,'CheckTracks')
                            Tracks = handles.Tracking.CheckTracks;
                            Tracks(Tracks(:,5) == ROI_selected,5) = newROI_ind;
                            Tracks(Tracks(:,5) > ROI_selected, 5) = Tracks(Tracks(:,5) > ROI_selected, 5) - 1;
                            handles.Tracking.CheckTracks = Tracks;

                        end
                        if isfield(handles,'PreAnalysis')
                            if isfield(handles.PreAnalysis,'Tracks_um')
                                Tracks = handles.PreAnalysis.Tracks_um;
                                Tracks(Tracks(:,5) == ROI_selected,5) = newROI_ind;
                                Tracks(Tracks(:,5) > ROI_selected,5) = Tracks(Tracks(:,5) > ROI_selected,5) - 1;
                                handles.PreAnalysis.Tracks_um = Tracks;
                            end
                            if isfield(handles.PreAnalysis,'NParticles')
                                if size(handles.PreAnalysis.NParticles,2) >= ROI_selected+1
                                    NParticles = handles.PreAnalysis.NParticles;
                                    NParticles(:,newROI_ind+1) = NParticles(:,newROI_ind+1) + NParticles(:,ROI_selected+1);
                                    NParticles(:,ROI_selected+1) = [];
                                    handles.PreAnalysis.NParticles = NParticles;
                                end
                            end
                        end

                        if isfield(handles.Tracking,'CheckParticles')
                            Particles = handles.Tracking.CheckParticles;
                            if size(Particles,2) > 8
                                ROI_col = 13;
                            else
                                ROI_col = 7;
                            end
                            Particles(Particles(:,ROI_col) == ROI_selected,13) = newROI_ind;
                            Particles(Particles(:,ROI_col) > ROI_selected,13) = Particles(Particles(:,ROI_col) > ROI_selected,13) - 1;
                            Particles = sortrows(Particles,[6,ROI_col]);
                            handles.Tracking.CheckParticles = Particles;
                        end
                    case 'Delete'
                        if isfield(handles.Tracking,'Centroids')
                            Centroids = handles.Tracking.Centroids;
                            Centroids(Centroids(:,7) == ROI_selected, :) = [];
                            Centroids(Centroids(:,7) > ROI_selected,7) = Centroids(Centroids(:,7) > ROI_selected,7) - 1;
                            Centroids = sortrows(Centroids,[6 7]);
                            handles.Tracking.Centroids = Centroids;
                        end

                        if isfield(handles.Tracking,'Particles')
                            Particles = handles.Tracking.Particles;
                            Particles(Particles(:,13) == ROI_selected,:) = [];
                            Particles(Particles(:,13) > ROI_selected,13) = Particles(Particles(:,13) > ROI_selected,13) - 1;
                            Particles = sortrows(Particles,[6 13]);
                            handles.Tracking.Particles = Particles;
                        end

                        if isfield(handles.Tracking,'Tracks')
                            Tracks = handles.Tracking.Tracks;
                            Tracks(Tracks(:,5) == ROI_selected,:) = [];
                            Tracks(Tracks(:,5) > ROI_selected, 5) = Tracks(Tracks(:,5) > ROI_selected, 5) - 1;
                            handles.Tracking.Tracks = Tracks;

                        end
                        if isfield(handles.Tracking,'CheckTracks')
                            Tracks = handles.Tracking.CheckTracks;
                            Tracks(Tracks(:,5) == ROI_selected,:) = [];
                            Tracks(Tracks(:,5) > ROI_selected, 5) = Tracks(Tracks(:,5) > ROI_selected, 5) - 1;
                            handles.Tracking.CheckTracks = Tracks;

                        end
                        if isfield(handles,'PreAnalysis')
                            if isfield(handles.PreAnalysis,'Tracks_um')
                                Tracks = handles.PreAnalysis.Tracks_um;
                                Tracks(Tracks(:,5) == ROI_selected,:) = [];
                                Tracks(Tracks(:,5) > ROI_selected,5) = Tracks(Tracks(:,5) > ROI_selected,5) - 1;
                                handles.PreAnalysis.Tracks_um = Tracks;
                            end
                            if isfield(handles.PreAnalysis,'NParticles')
                                if size(handles.PreAnalysis.NParticles,2) >= ROI_selected+1
                                    NParticles = handles.PreAnalysis.NParticles;
                                    NParticles(:,ROI_selected+1) = [];
                                    handles.PreAnalysis.NParticles = NParticles;
                                end

                            end
                        end

                        if isfield(handles.Tracking,'CheckParticles')
                            Particles = handles.Tracking.CheckParticles;
                            if size(Particles,2) > 8
                                ROI_col = 13;
                            else
                                ROI_col = 7;
                            end
                            Particles(Particles(:,ROI_col) == ROI_selected,:) = [];
                            Particles(Particles(:,ROI_col) > ROI_selected,13) = Particles(Particles(:,ROI_col) > ROI_selected,13) - 1;
                            Particles = sortrows(Particles,[6,ROI_col]);
                            handles.Tracking.CheckParticles = Particles;
                        end
                    case 'Cancel'
                        return

                end
            elseif max(ROI_nest_mat(:,ROI_selected)) == 0 && (isfield(handles.Tracking,'Centroids') || isfield(handles.Tracking,'Particles'))
                deletePartAns = questdlg('Deleting the ROI will remove Particle data','Delete Particles','OK','Cancel','Cancel');
                switch deletePartAns
                    case 'OK'
                        if length(handles.Process.ROIpos) == 1
                            if isfield(handles.Tracking,'Centroids')
                                handles.Tracking = rmfield(handles.Tracking,'Centroids');
                                set(handles.showParticles,'Value',0,'Enable','off')
                            end
                            if isfield(handles.Tracking,'Particles')
                                handles.Tracking = rmfield(handles.Tracking,'Particles');
                                set(handles.showParticles,'Value',0,'Enable','off')
                            end
                            if isfield(handles.Tracking,'CheckParticles')
                                handles.Tracking = rmfield(handles.Tracking,'CheckParticles');
                            end
                            if isfield(handles.Tracking,'Tracks')
                                handles.Tracking = rmfield(handles.Tracking,'Tracks');
                                set(handles.showTracks,'Value',0,'Enable','off')
                            end
                            if isfield(handles,'PreAnalysis')
                                handles = rmfield(handles,'PreAnalysis');
                            end
                        else
                            if isfield(handles.Tracking,'Centroids')
                                Centroids = handles.Tracking.Centroids;
                                Centroids(Centroids(:,7) == ROI_selected, :) = [];
                                Centroids(Centroids(:,7) > ROI_selected,7) = Centroids(Centroids(:,7) > ROI_selected,7) - 1;
                                Centroids = sortrows(Centroids,[6 7]);
                                handles.Tracking.Centroids = Centroids;
                            end

                            if isfield(handles.Tracking,'Particles')
                                Particles = handles.Tracking.Particles;
                                Particles(Particles(:,13) == ROI_selected,:) = [];
                                Particles(Particles(:,13) > ROI_selected,13) = Particles(Particles(:,13) > ROI_selected,13) - 1;
                                Particles = sortrows(Particles,[6 13]);
                                handles.Tracking.Particles = Particles;
                            end
                            if isfield(handles.Tracking,'Tracks')
                                Tracks = handles.Tracking.Tracks;
                                Tracks(Tracks(:,5) == ROI_selected,:) = [];
                                Tracks(Tracks(:,5) > ROI_selected, 5) = Tracks(Tracks(:,5) > ROI_selected, 5) - 1;
                                handles.Tracking.Tracks = Tracks;

                            end
                            if isfield(handles.Tracking,'CheckTracks')
                                Tracks = handles.Tracking.CheckTracks;
                                Tracks(Tracks(:,5) == ROI_selected,:) = [];
                                Tracks(Tracks(:,5) > ROI_selected, 5) = Tracks(Tracks(:,5) > ROI_selected, 5) - 1;
                                handles.Tracking.CheckTracks = Tracks;

                            end
                            if isfield(handles,'PreAnalysis')
                                if isfield(handles.PreAnalysis,'Tracks_um')
                                    Tracks = handles.PreAnalysis.Tracks_um;
                                    Tracks(Tracks(:,5) == ROI_selected,:) = [];
                                    Tracks(Tracks(:,5) > ROI_selected,5) = Tracks(Tracks(:,5) > ROI_selected,5) - 1;
                                    handles.PreAnalysis.Tracks_um = Tracks;
                                end
                                if isfield(handles.PreAnalysis,'NParticles')
                                    NParticles = handles.PreAnalysis.NParticles;
                                    NParticles(:,ROI_selected+1) = [];
                                    handles.PreAnalysis.NParticles = NParticles;

                                end
                            end

                            if isfield(handles.Tracking,'CheckParticles')
                                Particles = handles.Tracking.CheckParticles;
                                if size(Particles,2) > 8
                                    ROI_col = 13;
                                else
                                    ROI_col = 7;
                                end
                                Particles(Particles(:,ROI_col) == ROI_selected,:) = [];
                                Particles(Particles(:,ROI_col) > ROI_selected,13) = Particles(Particles(:,ROI_col) > ROI_selected,13) - 1;
                                Particles = sortrows(Particles,[6,ROI_col]);
                                handles.Tracking.CheckParticles = Particles;
                            end

                        end
                    case 'Cancel'
                        return

                end
            end
        end
        %Delete the ROI from the listbox
        ROI_list = get(handles.ROIList,'String');
        if length(ROI_list) > 1


            ROI_listb = cell(length(ROI_list)-1,1);
            ind = 1;
            for i = 1:length(ROI_list)
                if i ~= ROI_selected
                    ROI_listb{ind,:} = ROI_list{i,:};
                    ind = ind +1;
                end
            end
            set(handles.ROIList,'String',ROI_listb);
            set(handles.ROIList,'Value',1);
            if size(handles.Process.ROIpos,2) > 1
                ROIarea_px = handles.Process.ROIarea_px(1,handles.Current.Ix);
            else
                ROIarea_px = handles.Process.ROIarea_px(1);
            end


            px_len = handles.Parameters.Acquisition.pixelSize;
            px_area = px_len.^2;

            ROIarea_um = px_area.*ROIarea_px;
            str = sprintf('%3.2d pixels, %3.1f sq. um', ROIarea_px,ROIarea_um);

            set(handles.ROIareaField,'String', str);

            %Remove the ROI data from the GUI data
            if isfield(handles.Process,'ROIpos')
                ind = 1;
                ROIpos_tmp = cell(size(handles.Process.ROIpos,1)-1,size(handles.Process.ROIpos,2));
                ROIimage_tmp = cell(size(handles.Process.ROIpos,1)-1,size(handles.Process.ROIpos,2));
                ROIlabel_tmp = cell(size(handles.Process.ROIpos,1)-1,1);
                for i = 1:size(handles.Process.ROIpos,1)
                    if i ~= ROI_selected
                        ROIpos_tmp(ind,:) = handles.Process.ROIpos(i,:);
                        ROIimage_tmp(ind,:) = handles.Process.ROIimage(i,:);
                        ROIlabel_tmp(ind,:) = handles.Process.ROIlabel(i,:);
                        ROIarea_tmp(ind,:) = handles.Process.ROIarea_px(i,:);
                        if isfield(handles.Process,'ROICentroid')
                            ROICentroid_tmp(ind,:) = handles.Process.ROICentroid(i,:);
                        end
                        ind = ind + 1;
                    end
                end
                handles.Process.ROIpos = ROIpos_tmp;
                handles.Process.ROIimage = ROIimage_tmp;
                handles.Process.ROIlabel = ROIlabel_tmp;
                handles.Process.ROIarea_px = ROIarea_tmp;
                if isfield(handles.Process,'ROICentroid')
                    handles.Process.ROICentroid = ROICentroid_tmp;
                end
            end
            %Remove the class
            if ~isempty(handles.Process.ROIClass)
                if ~isempty(handles.Process.ROIClass{1,:}) && iscell(handles.Process.ROIClass{1,:})
                    ind = 1;
                    ROIClass_tmp = cell(length(handles.Process.ROIClass)-1,1);
                    for i = 1:length(handles.Process.ROIClass)
                        if i ~= ROI_selected
                            ROIClass_tmp{ind,:} = handles.Process.ROIClass{i,:};

                            ind = ind+1;
                        else
                            ROIClass_rem = handles.Process.ROIClass{i,:};
                        end
                    end
                    handles.Process.ROIClass = ROIClass_tmp;
                    remClass = 1;
                    for i = 1:length(handles.Process.ROIClass)
                        if strcmp(ROIClass_rem,handles.Process.ROIClass{i,:})
                            remClass = 0;
                            break
                        end
                    end
                    if remClass == 1

                        for i = 1:length(handles.Process.AllROIClasses)
                            if strcmp(ROIClass_rem,handles.Process.AllROIClasses{i,:})
                                handles.Process.AllROIClasses{i,:} = [];
                                break
                            end
                        end
                    end


                end
            end

            %Replot the image, remaining ROIs, and particles
            set(handles.axes1,'NextPlot','replacechildren');
            imagesc(handles.Current.Image, handles.Current.clims);
            if size(handles.Process.ROIpos,2) > 1
                ROI = handles.Process.ROIpos(:,handles.Current.Ix);
            else
                ROI = handles.Process.ROIpos(:,1);
            end
            %             axis image;
            plotROI(ROI);
            if get(handles.showParticles,'Value')
                if handles.isFitPSF
                    plotParticle(handles.Tracking.Particles, ...
                        handles.Current.Ix, handles.isFitPSF);
                else
                    plotParticle(handles.Tracking.Centroids, ...
                        handles.Current.Ix, handles.isFitPSF);
                end
            end

        else
            %if this is the last remaining ROI, make it appear as it did at
            %the beginning
            set(handles.ROIList,'String','');
            set(handles.ROIList,'Value',1);
            handles.Process = rmfield(handles.Process,{'ROIpos','ROIimage','ROIlabel'});
            handles.Process.ROIClass = [];
            if isfield(handles.Process,'AllROIClasses')
                handles.Process = rmfield(handles.Process,'AllROIClasses');
            end
            set(handles.roiRemovePush,'Enable','off');
            set(handles.roiNamePush,'Enable','off');
            set(handles.CopyROI,'Enable','off');
            %Replot the image & remaining ROIs
            set(handles.axes1,'NextPlot','replacechildren');
            imagesc(handles.Current.Image, handles.Current.clims);
            %             axis image;
        end


        % Update handles structure
        guidata(hObject, handles);

    case 'No'
        return
end

guidata(hObject,handles);



% --- Executes on button press in roiNamePush.
function roiNamePush_Callback(hObject, eventdata, handles)
% hObject    handle to roiNamePush (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

ROI_list = get(handles.ROIList,'String');
ROIselected = get(handles.ROIList,'Value');

def_name = {ROI_list{ROIselected,:}};

ROI_label = inputdlg('Specify a new label for the selected ROI:','ROI label',1,def_name);

ROI_list{ROIselected,:} = ROI_label{1,:};

set(handles.ROIList,'String',ROI_list);

handles.Process.ROIlabel = ROI_list;

% Update handles structure
guidata(hObject, handles);

% --------------------------------------------------------------------
function TwoColorSMC_Callback(hObject, eventdata, handles)
% hObject    handle to TwoColorSMC (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
if isfield(handles,'Tracking')
    if isfield(handles.Tracking,'Particles')
        if ~isempty(handles.Tracking.Particles)
            UseCurrentAns = questdlg('Use the current analysis as 1 of the channels?', 'Export Data','Yes','No','Cancel','Yes');
            switch UseCurrentAns
                case 'Yes'
                    TwoColorSMcoloc_GUI(handles.Data,handles.Process,handles.Tracking,handles.PreAnalysis,handles.Parameters);

                case 'No'
                    TwoColorSMcoloc_GUI();
                case 'Cancel'
                    return
            end
        else
            TwoColorSMcoloc_GUI();
        end
    else
        TwoColorSMcoloc_GUI();
    end
else
    TwoColorSMcoloc_GUI();
end




% --------------------------------------------------------------------
function ImportSOS_Callback(hObject, eventdata, handles)
% hObject    handle to ImportSOS (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%Check that an image is loaded and ROI is selected
if ~isfield(handles,'Data')
    msgbox('Load in Image data first','No image data');
    return
else
    if ~isfield(handles.Data,'imageStack')
        msgbox('Load in Image data first','No image data');
        return
    else
        if isempty(handles.Data.imageStack)
            msgbox('Load in Image data first','No image data');
            return
        end
    end

end

if ~isfield(handles,'Process')
    msgbox('Specify ROI(s) first','No ROI data');
    return
else
    if  ~isfield(handles.Process,'ROIpos')
        msgbox('Specify ROI(s) first','No ROI data');
        return
    else
        if isempty(handles.Process.ROIpos)
            msgbox('Specify ROI(s) first','No ROI data');
            return
        end
    end
end

if ~isempty(handles.Tracking)
    answer = questdlg('Tracking data already available. Do you want to overwrite it?',...
        'Overwrite?','Keep', 'Overwrite', 'Keep');
else
    answer = 'Overwrite';
end

switch answer
    case 'Overwrite'

        set(handles.showTracks, 'Value', 0);
        set(handles.showTracks, 'Enable', 'off');
        delete(findobj(gca,'Color','g'));
        set(handles.TrackPopUp, 'Value',1);
        set(handles.TrackPopUp, 'Enable', 'off');

        % Empty vectors with Tracking and Analysis data;
        handles.Tracking = [];
        handles.PreAnalysis = [];
        handles.Analysis = [];





        if isfield(handles.Data,'pathName')
            defDir = handles.Data.pathName;
        else
            defDir = pwd;
        end
        title_str = 'Select folder containing SOS detection & tracking results';
        if ~ispc; menu(title_str,'OK'); end
        SOSfolder = uigetdir(defDir,'Select folder containing SOS detection & tracking results');

        if SOSfolder ~= 0
            folderContents = dir(SOSfolder);
            foundDetections = 0;
            foundTracking = 0;
            foundParamters = 0;
            %Go through the folder contents searching for the appropriate files
            for i = 1:length(folderContents)
                if strcmp(folderContents(i).name,'detections.txt')
                    foundDetections = i;
                end
                if strcmp(folderContents(i).name,'tracks.simple.filtered.txt')
                    foundTracking = i;
                end
                if strcmp(folderContents(i).name,'parameters.txt')
                    foundParameters = i;
                end
                %If they have both been found, we can stop the search
                if foundTracking > 0 && foundDetections > 0 && foundParameters > 0
                    break
                end
            end
            %if we don't find any of these files, we can't continue
            if foundDetections == 0
                msgbox('Could not locate detections.txt in selected folder', 'No Particle Data');
                return
            end

            if foundTracking == 0
                msgbox('Could not locate tracking.simple.filtered.txt in selected folder', 'No Tracking Data');
                return
            end

            if foundParameters == 0
                msgbox('Could not locate parameters.txt in selected folder', 'No Tracking Data');
                return
            end
            %specify data size & format
            sizeP = [10 Inf];
            sizeT = [8 Inf];

            formatSpec = '%f';

            % read in Particle Data
            fidP = fopen([SOSfolder,filesep,'detections.txt'],'r');
            SOSParticles = fscanf(fidP,formatSpec,sizeP);
            SOSParticles = SOSParticles';
            fclose(fidP);

            %read in Tracking Data
            fidT = fopen([SOSfolder,filesep,'tracks.simple.filtered.txt'],'r');
            SOSTracks = fscanf(fidT,formatSpec,sizeT);
            SOSTracks = SOSTracks';
            fclose(fidT);

            %read in Parameters
            fid = fopen([SOSfolder,filesep,'parameters.txt'],'r');
            tline1 = fgetl(fid); %first line of file is text, which we don't need
            SOSParams = fscanf(fid,formatSpec);
            fclose(fid);

            handles.Parameters.Used.Tracking(1) = SOSParams(7); %loBP (~s_min)
            handles.Parameters.Used.Tracking(2) = SOSParams(8); %hiBP (~s_max)
            handles.Parameters.Used.Tracking(3) = SOSParams(5); %Threshold (I_min)
            handles.Parameters.Used.Tracking(4) = SOSParams(10); %windowSize(masksize)
            handles.Parameters.Used.Tracking(5) = 3*SOSParams(3); %maxJump (sigma_diffusion)
            handles.Parameters.Used.Tracking(6) = 1; %fillGaps (always 1)
            handles.Parameters.Used.Tracking(7) = SOSParams(15); %shortestTrack (deltaT)
            set(handles.thresholdEdit,'String',num2str(SOSParams(5)));
            %initialize a vector to put the particle data from SOS into the same
            %format expected here
            Particles = zeros(size(SOSParticles,1),13);

            Particles(:,1) = SOSParticles(:,1)+1; %x position
            Particles(:,2) = SOSParticles(:,2)+1; %y position
            Particles(:,3) = SOSParticles(:,4); %Integrated Intensity

            Particles(:,6) = SOSParticles(:,3) + 1;

            Particles(:,8) = SOSParticles(:,5); %sigma

            Particles(:,10) = SOSParticles(:,1)+1; %X position (Gauss fit)
            Particles(:,11) = SOSParticles(:,2)+1; %Y position (Gauss fit)
            Particles(:,12) = SOSParticles(:,6); %SSR of fit (don't think it's included)




            %initialize a vector to put the tracking data from SOS into the same
            %format expected here
            Tracks = zeros(size(SOSTracks,1),5);

            Tracks(:,1) = SOSTracks(:,2)+1; % x position
            Tracks(:,2) = SOSTracks(:,3)+1; % y position
            Tracks(:,3) = SOSTracks(:,1) + 1; % frame number
            Tracks(:,4) = SOSTracks(:,4) + 1; % Particle Number

            %ensure that there are no gaps in the tracks
            Tracks_all = [];
            for i = 1:max(Tracks(:,4))

                curTrack = Tracks(Tracks(:,4) == i,:);
                curTrack2 = [];
                if ~isempty(curTrack)
                    minFrame = min(curTrack(:,3));
                    maxFrame = max(curTrack(:,3));
                    for j = minFrame:maxFrame
                        if isempty(curTrack(curTrack(:,3) == j,:))
                            lastPt = j-1;
                            lastJmp = 1;
                            while isempty(curTrack(curTrack(:,3) == lastPt,:))
                                lastPt = lastPt - 1;
                                lastJmp = lastJmp + 1;
                            end
                            nextPt = j+1;
                            nextJmp = 1;
                            while isempty(curTrack(curTrack(:,3) == nextPt,:))
                                nextPt = nextPt + 1;
                                nextJmp = nextJmp + 1;
                            end
                            AddPt(1,3) = j;
                            AddPt(1,4) = i;
                            AddPt(1,5) = 0;
                            lastX = curTrack(curTrack(:,3) == lastPt,1);
                            lastY = curTrack(curTrack(:,3) == lastPt,2);
                            nextX = curTrack(curTrack(:,3) == nextPt,1);
                            nextY = curTrack(curTrack(:,3) == nextPt,2);
                            AddPt(1,1) = ((lastX*nextJmp) + (nextX*lastJmp))/(nextJmp+lastJmp);
                            AddPt(1,2) = ((lastY*nextJmp) + (nextY*lastJmp))/(nextJmp+lastJmp);
                            curTrack2 = [curTrack2; AddPt];
                            Particles2Add = [AddPt(1,1:2), 0, 0, 0, AddPt(1,3), 0,0,0,AddPt(1,1:2),0,0];
                            Particles = [Particles;Particles2Add];
                        else
                            curTrack2 = [curTrack2; curTrack(curTrack(:,3) == j,:)];
                        end
                    end
                end
                Tracks_all = [Tracks_all; curTrack2];
            end
            Particles2 = InsideROIcheck2(Particles,handles.Process.ROIimage);

            handles.Tracking.Particles = Particles2;
            Tracks2 = InsideROIcheck2(Tracks_all,handles.Process.ROIimage);

            handles.Tracking.Tracks = Tracks2;
            handles.Current.Tracks = handles.Tracking.Tracks;
            set(handles.showParticles,'Enable','on');
            set(handles.showTracks,'Enable','on');
            handles.isFitPSF = 1;


            set(handles.CheckTrackMenu,'Enable','on')

            set(handles.Track_Preprocess,'Enable','on');
            set(handles.HistD_Analysis,'Enable','on');
            set(handles.Bound_Analysis,'Enable','on');
            set(handles.Export_Params,'Enable','on');
        end
end

guidata(hObject,handles);


% --- Executes on button press in LoadROIfromFile.
function LoadROIfromFile_Callback(hObject, eventdata, handles)
% hObject    handle to LoadROIfromFile (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
title_str = 'Select Matlab File with ROI data';
if ~ispc; menu(title_str,'OK'); end
[FileName,PathName] = ...
    uigetfile('.mat','Select Matlab File with ROI data');

if FileName ~= 0
    set(handles.StatusText,'String','Reading MAT file to extract ROIs...');
    drawnow;
    ListVar = whos('-file',[PathName,FileName]);
    if ismember('Results',{ListVar.name})
        IN = load([PathName, FileName]);
        if isfield(IN.Results.Process,'ROIpos')
            if ~isempty(IN.Results.Process.ROIpos)
                handles.Process.ROIpos = IN.Results.Process.ROIpos;
                handles.Process.ROIimage = IN.Results.Process.ROIimage;
                handles.Process.ROIlabel = IN.Results.Process.ROIlabel;
                %Add classes if they exist
                if isfield(IN.Results.Process,'ROIClass')
                    handles.Process.ROIClass = IN.Results.Process.ROIClass;
                    if ~isempty(IN.Results.Process.ROIClass)
                        if ~isempty(IN.Results.Process.ROIClass{1,:}) && iscell(IN.Results.Process.ROIClass{1,:})
                            handles.Process.AllROIClasses = IN.Results.Process.AllROIClasses;
                        end
                    end
                end
                set(handles.roiNamePush,'Enable','on');
                set(handles.roiRemovePush,'Enable','on');
                nROIs = length(handles.Process.ROIpos);
                for i = 1:nROIs
                    ROI_list{i,:} = handles.Process.ROIlabel{i,:};

                end
                if size(handles.Process.ROIpos,2) > 1
                    ROI = handles.Process.ROIpos(:,handles.Current.Ix);
                else
                    ROI = handles.Process.ROIpos(:,1);
                end
                plotROI(ROI);
                set(handles.ROIList,'String',ROI_list);
                set(handles.findpeakButton,'Enable','on');
                set(handles.DetectThreshScan,'Enable','on');
            end
        end
    end

    set(handles.StatusText,'String','Reading MAT file to extract ROIs...Done');
    drawnow;

end

guidata(hObject,handles);


% --------------------------------------------------------------------
function uTrackImport_Callback(hObject, eventdata, handles)
% hObject    handle to uTrackImport (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%Check that an image is loaded and ROI is selected
if ~isfield(handles,'Data')
    msgbox('Load in Image data first','No image data');
    return
else
    if ~isfield(handles.Data,'imageStack')
        msgbox('Load in Image data first','No image data');
        return
    else
        if isempty(handles.Data.imageStack)
            msgbox('Load in Image data first','No image data');
            return
        end
    end

end

if ~isfield(handles,'Process')
    msgbox('Specify ROI(s) first','No ROI data');
    return
else
    if  ~isfield(handles.Process,'ROIpos')
        msgbox('Specify ROI(s) first','No ROI data');
        return
    else
        if isempty(handles.Process.ROIpos)
            msgbox('Specify ROI(s) first','No ROI data');
            return
        end
    end
end

if ~isempty(handles.Tracking)
    answer = questdlg('Tracking data already available. Do you want to overwrite it?',...
        'Overwrite?','Keep', 'Overwrite', 'Keep');
else
    answer = 'Overwrite';
end

switch answer
    case 'Overwrite'
        set(handles.showTracks, 'Value', 0);
        set(handles.showTracks, 'Enable', 'off');
        delete(findobj(gca,'Color','g'));
        set(handles.TrackPopUp, 'Value',1);
        set(handles.TrackPopUp, 'Enable', 'off');

        % Empty vectors with Tracking and Analysis data;
        handles.Tracking = [];
        handles.PreAnalysis = [];
        handles.Analysis = [];

        if isfield(handles.Data,'pathName')
            defDir = handles.Data.pathName;
        else
            defDir = pwd;
        end
        title_str = 'Select folder containing uTrack detection & tracking results';
        if ~ispc; menu(title_str,'OK'); end
        uTfolder = uigetdir(defDir,'Select folder containing uTrack detection & tracking results');

        if uTfolder ~= 0

            ParticleFile = [uTfolder, filesep, 'GaussianMixtureModels',filesep,'detections_for_channel_1',filesep,'Channel_1_detection_result.mat'];
            TrackFile = [uTfolder,filesep,'tracks',filesep,'Channel_1_tracking_result.mat'];

            PartIN = load(ParticleFile);
            TrackIN = load(TrackFile);

            PartStruct = PartIN.movieInfo;
            TrackStruct = TrackIN.tracksFinal;
            handles.Parameters.Used.Tracking(1) = 0; %loBP (~s_min)
            handles.Parameters.Used.Tracking(2) = 100; %hiBP (~s_max)
            handles.Parameters.Used.Tracking(3) = 0; %Threshold (I_min)
            handles.Parameters.Used.Tracking(4) = 0; %windowSize(masksize)
            handles.Parameters.Used.Tracking(5) = 0;

            handles.Parameters.Used.Tracking(6) = 4; %maxJump (sigma_diffusion)
            handles.Parameters.Used.Tracking(7) = 0;
            Particles = [];
            for i = 1:size(PartStruct,1)
                Particles_tmp = zeros(size(PartStruct(i).xCoord,1),13);
                for j = 1:size(PartStruct(i).xCoord,1)
                    Particles_tmp(j,1) = PartStruct(i).xCoord(j,1);
                    Particles_tmp(j,2) = PartStruct(i).yCoord(j,1);
                    Particles_tmp(j,3) = PartStruct(i).amp(j,1);
                    Particles_tmp(j,6) = i;
                    Particles_tmp(j,8) = PartStruct(i).xCoord(j,2);
                    Particles_tmp(j,10) = PartStruct(i).xCoord(j,1);
                    Particles_tmp(j,11) = PartStruct(i).yCoord(j,1);
                end
                Particles = [Particles; Particles_tmp];

            end


            Tracks = [];
            for i = 1:size(TrackStruct,1)
                nPts = size(TrackStruct(i).tracksFeatIndxCG,2);
                TrackPtData = reshape(TrackStruct(i).tracksCoordAmpCG,8,nPts);
                TrackPtData = TrackPtData';
                tVec = (TrackStruct(i).seqOfEvents(TrackStruct(i).seqOfEvents(:,2) == 1,1):TrackStruct(i).seqOfEvents(TrackStruct(i).seqOfEvents(:,2) == 2,1))';
                Tracks_tmp = zeros(nPts,5);

                Tracks_tmp(:,1) = TrackPtData(:,1); % x position
                Tracks_tmp(:,2) = TrackPtData(:,2); % y position
                Tracks_tmp(:,3) = tVec; % frame number
                Tracks_tmp(:,4) = i; % Particle Number
                Tracks = [Tracks; Tracks_tmp];
            end
            Particles2 = InsideROIcheck2(Particles,handles.Process.ROIimage);

            handles.Tracking.Particles = Particles2;
            Tracks2 = InsideROIcheck2(Tracks,handles.Process.ROIimage);

            handles.Tracking.Tracks = Tracks2;
            handles.Current.Tracks = handles.Tracking.Tracks;
            set(handles.showParticles,'Enable','on');
            set(handles.showTracks,'Enable','on');
            handles.isFitPSF = 1;

            set(handles.CheckTrackMenu,'Enable','on')
            set(handles.Track_Preprocess,'Enable','on');
            set(handles.HistD_Analysis,'Enable','on');
            set(handles.Bound_Analysis,'Enable','on');
            set(handles.Export_Params,'Enable','on');

            guidata(hObject,handles);
        end
end


% --------------------------------------------------------------------
function Gmask_tracks_Callback(hObject, eventdata, handles)
% hObject    handle to Gmask_tracks (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

defPar(1) = 0.0646;
defPar(2) = 1.40;
defPar(3) = 0.515;
defPar(4) = 7;
defaults = {num2str(defPar(1)), num2str(defPar(2)), ...
    num2str(defPar(3)), num2str(defPar(4))};
prompt = {'Pixel Size',...
    'Objective N.A.',...
    'Emission Wavelength',...
    'Window Size'};
dlgtitle = 'Parameters for Gaussian Fitting';
AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);
if ~isempty(AnalysisParam)
    Param.pixelSize = str2double(AnalysisParam{1});
    Param.NA = str2double(AnalysisParam{2});
    Param.wavelength = str2double(AnalysisParam{3});
    Param.windowSize = str2double(AnalysisParam{4});

    if isfield(handles.Tracking,'CheckTracks')
        Tracks = handles.Tracking.CheckTracks;
    else
        Tracks = handles.Tracking.Tracks;
    end
    gmask_props = Particle_Intensities(handles.Data.imageStack,Tracks,Param);

    if isfield(handles,'PreAnalysis') && ~isempty(handles.PreAnalysis)
        handles.PreAnalysis.Tracks_um(:,8) = gmask_props(:,3);
    end
end

writeTrkFiles = questdlg('Do you want to create .trk files for each track?','Save .trk files','Yes','No','Yes');

if strcmp(writeTrkFiles,'Yes')
    baseName = [handles.Data.pathName filesep handles.Data.fileName(1:end-4)];
    for i = 1:max(handles.PreAnalysis.Tracks_um(:,4))
        d = num2str(i);
        curTrack = handles.Tracking.CheckTracks(handles.Tracking.CheckTracks(:,4) == i,:);
        curTrack2 = handles.PreAnalysis.Tracks_um(handles.PreAnalysis.Tracks_um(:,4) == i,:);
        fid = fopen([baseName, '_p',d, '.trk'],'w');
        for j = 1:size(curTrack,1)
            fprintf(fid,'%11.3f\t %11.3f\t %11.3f\t %11.3f\t %11.3f\n',curTrack(j,1),curTrack(j,2),curTrack2(j,8),curTrack(j,3)-1,0);
        end
        fclose(fid);

    end
end

guidata(hObject,handles);




% --- Executes on button press in AdjCntr.
function AdjCntr_Callback(hObject, eventdata, handles)
% hObject    handle to AdjCntr (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

handles.Current.clims = [min(min(handles.Current.Image))...
        max(max(handles.Current.Image))];

%update Intensity sliders & edit boxes
set(handles.BlackValSlider,'Val',handles.Current.clims(1));
set(handles.WhiteValSlider,'Val',handles.Current.clims(2));

set(handles.BlackValEdit,'String',num2str(round(double(handles.Current.clims(1))*100)/100));
set(handles.WhiteValEdit,'String',num2str(round(double(handles.Current.clims(2))*100)/100));

set(handles.axes1,'NextPlot','replacechildren');
imagesc(handles.Current.Image, handles.Current.clims);       % plot image
% axis image;
if get(handles.showParticles, 'Value')
    if handles.isFitPSF
        plotParticle(handles.Tracking.Particles, ...
            handles.Current.Ix, handles.isFitPSF);
    else
        plotParticle(handles.Tracking.Centroids, ...
            handles.Current.Ix, handles.isFitPSF);
    end
end

if get(handles.showTracks, 'Value')
    plotTracks(handles.Current.Tracks, handles.Current.Ix);
end

if isfield(handles.Process,'ROIpos')
    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);

end
impixelinfo
guidata(hObject,handles);

% --- Executes on slider movement.
function WhiteValSlider_Callback(hObject, eventdata, handles)
% hObject    handle to WhiteValSlider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'Value') returns position of slider
%        get(hObject,'Min') and get(hObject,'Max') to determine range of slider
BlackLevel = get(handles.BlackValSlider,'Val');
WhiteLevel = get(hObject,'Val');
if WhiteLevel == 0
    WhiteLevel = 0.1;
end

if WhiteLevel <= BlackLevel
    BlackLevel = WhiteLevel-0.1;
    set(handles.BlackValSlider,'Val',BlackLevel);
end

set(handles.BlackValEdit,'String',num2str(round(double(BlackLevel)*100)/100));
set(handles.WhiteValEdit,'String',num2str(round(double(WhiteLevel)*100)/100));
handles.Current.clims = [BlackLevel WhiteLevel];
%Update the saved clims
if get(handles.imagePopup, 'Value') == 1
    handles.Data.clims = handles.Current.clims;
else
    handles.Process.clims = handles.Current.clims;
end
set(handles.axes1,'NextPlot','replacechildren');
imagesc(handles.Current.Image, handles.Current.clims);       % plot image

%Plot ROI

if get(handles.showParticles, 'Value')
    if handles.isFitPSF
        plotParticle(handles.Tracking.Particles, ...
            handles.Current.Ix, handles.isFitPSF);
    else
        plotParticle(handles.Tracking.Centroids, ...
            handles.Current.Ix, handles.isFitPSF);
    end
end

if get(handles.showTracks, 'Value')
    plotTracks(handles.Current.Tracks, handles.Current.Ix);
end

if isfield(handles.Process,'ROIpos')
    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);

end
impixelinfo
guidata(hObject,handles);

% --- Executes during object creation, after setting all properties.
function WhiteValSlider_CreateFcn(hObject, eventdata, handles)
% hObject    handle to WhiteValSlider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: slider controls usually have a light gray background.
if isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor',[.9 .9 .9]);
end


% --- Executes on slider movement.
function BlackValSlider_Callback(hObject, eventdata, handles)
% hObject    handle to BlackValSlider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'Value') returns position of slider
%        get(hObject,'Min') and get(hObject,'Max') to determine range of slider
MaxBrightnessStack = get(handles.BlackValSlider,'Max');

BlackLevel = get(hObject,'Val');
WhiteLevel = get(handles.WhiteValSlider,'Val');

if BlackLevel == MaxBrightnessStack
    BlackLevel = MaxBrightnessStack -0.1;
end
if BlackLevel >= WhiteLevel
    WhiteLevel = BlackLevel+0.1;
    set(handles.WhiteValSlider,'Val',WhiteLevel);
end

set(handles.BlackValEdit,'String',num2str(round(double(BlackLevel)*100)/100));
set(handles.WhiteValEdit,'String',num2str(round(double(WhiteLevel)*100)/100));
handles.Current.clims = [BlackLevel WhiteLevel];
%Update the saved clims
if get(handles.imagePopup, 'Value') == 1
    handles.Data.clims = handles.Current.clims;
else
    handles.Process.clims = handles.Current.clims;
end

set(handles.axes1,'NextPlot','replacechildren');
imagesc(handles.Current.Image, handles.Current.clims);       % plot image

if get(handles.showParticles, 'Value')
    if handles.isFitPSF
        plotParticle(handles.Tracking.Particles, ...
            handles.Current.Ix, handles.isFitPSF);
    else
        plotParticle(handles.Tracking.Centroids, ...
            handles.Current.Ix, handles.isFitPSF);
    end
end

if get(handles.showTracks, 'Value')
    plotTracks(handles.Current.Tracks, handles.Current.Ix);
end

if isfield(handles.Process,'ROIpos')
    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);

end
impixelinfo
guidata(hObject,handles);

% --- Executes during object creation, after setting all properties.
function BlackValSlider_CreateFcn(hObject, eventdata, handles)
% hObject    handle to BlackValSlider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: slider controls usually have a light gray background.
if isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor',[.9 .9 .9]);
end



function BlackValEdit_Callback(hObject, eventdata, handles)
% hObject    handle to BlackValEdit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of BlackValEdit as text
%        str2double(get(hObject,'String')) returns contents of BlackValEdit as a double
MaxBrightnessStack = get(handles.BlackValSlider,'Max');

BlackLevel = str2double(get(hObject,'String'));
%Make sure we don't try to set the brightness outside of the slider limits
if BlackLevel < 0
    BlackLevel = 0;
elseif BlackLevel > MaxBrightnessStack
    BlackLevel = MaxBrightnessStack-0.1;
end

set(hObject,'String',num2str(round(double(BlackLevel)*100)/100));
WhiteLevel = str2double(get(handles.WhiteValEdit,'String'));

if BlackLevel >= WhiteLevel
    WhiteLevel = BlackLevel+0.1;
    set(handles.WhiteValEdit,'String',num2str(round(double(WhiteLevel)*100)/100));
end

set(handles.BlackValSlider,'Val',BlackLevel);
set(handles.WhiteValSlider,'Val',WhiteLevel);
handles.Current.clims = [BlackLevel WhiteLevel];

%Update the saved clims
if get(handles.imagePopup, 'Value') == 1
    handles.Data.clims = handles.Current.clims;
else
    handles.Process.clims = handles.Current.clims;
end

set(handles.axes1,'NextPlot','replacechildren');
imagesc(handles.Current.Image, handles.Current.clims);       % plot image

%Plot ROI

if get(handles.showParticles, 'Value')
    if handles.isFitPSF
        plotParticle(handles.Tracking.Particles, ...
            handles.Current.Ix, handles.isFitPSF);
    else
        plotParticle(handles.Tracking.Centroids, ...
            handles.Current.Ix, handles.isFitPSF);
    end
end

if get(handles.showTracks, 'Value')
    plotTracks(handles.Current.Tracks, handles.Current.Ix);
end

if isfield(handles.Process,'ROIpos')
    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);

end
impixelinfo



guidata(hObject,handles);

% --- Executes during object creation, after setting all properties.
function BlackValEdit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to BlackValEdit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function WhiteValEdit_Callback(hObject, eventdata, handles)
% hObject    handle to WhiteValEdit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of WhiteValEdit as text
%        str2double(get(hObject,'String')) returns contents of WhiteValEdit as a double
MaxBrightnessStack = get(handles.BlackValSlider,'Max');

WhiteLevel = str2double(get(hObject,'String'));
%Make sure we don't try to set the brightness outside of the slider limits
if WhiteLevel < 0
    WhiteLevel = 0.1;
elseif WhiteLevel > MaxBrightnessStack
    WhiteLevel = MaxBrightnessStack;
end

set(hObject,'String',num2str(round(double(WhiteLevel)*100)/100));
BlackLevel = str2double(get(handles.BlackValEdit,'String'));

if WhiteLevel <= BlackLevel
    BlackLevel = WhiteLevel-0.1;
    set(handles.BlackValEdit,'String',num2str(round(double(BlackLevel)*100)/100));
end

set(handles.BlackValSlider,'Val',BlackLevel);
set(handles.WhiteValSlider,'Val',WhiteLevel);
handles.Current.clims = [BlackLevel WhiteLevel];
%Update the saved clims
if get(handles.imagePopup, 'Value') == 1
    handles.Data.clims = handles.Current.clims;
else
    handles.Process.clims = handles.Current.clims;
end

set(handles.axes1,'NextPlot','replacechildren');
imagesc(handles.Current.Image, handles.Current.clims);       % plot image

if get(handles.showParticles, 'Value')
    if handles.isFitPSF
        plotParticle(handles.Tracking.Particles, ...
            handles.Current.Ix, handles.isFitPSF);
    else
        plotParticle(handles.Tracking.Centroids, ...
            handles.Current.Ix, handles.isFitPSF);
    end
end

if get(handles.showTracks, 'Value')
    plotTracks(handles.Current.Tracks, handles.Current.Ix);
end

if isfield(handles.Process,'ROIpos')
    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);

end
impixelinfo
guidata(hObject,handles);

% --- Executes during object creation, after setting all properties.
function WhiteValEdit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to WhiteValEdit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --------------------------------------------------------------------
function ImportMMorphROIs_Callback(hObject, eventdata, handles)
% hObject    handle to ImportMMorphROIs (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
title_str = 'Open Metamorph ROI log file';
if ~ispc; menu(title_str,'OK'); end
[roiFile,filepath] = uigetfile('*.log','Open Metamorph ROI log file',handles.Data.pathName);

if ~iscell(roiFile)
    roiFile2{1,:} = roiFile;
    roiFile = roiFile2;
end

if roiFile{1,:} ~= 0
    imageStr = inputdlg('Enter the pattern to search for in the Outline file','File pattern',1,{handles.Data.fileName(1:7)});

    fid = fopen([filepath,filesep,roiFile{1,:}],'r');
    ind = 1;
    str_ind = 1;
    tmp = fscanf(fid,'%s',1);
    while ~strcmp(tmp,'')

        if strcmp(tmp,'Calibrations:')
            for m = 1:19
                tmp = fscanf(fid,'%s',1);
            end
        end

        if rem(ind,7) == 1
            Im_names{str_ind,:} = tmp;
            ind = ind + 1;
        elseif rem(ind,7) == 2
            RegName{str_ind,:} = tmp;
            ind = ind + 1;
        elseif rem(ind,7) == 3
            Area(str_ind,:) = str2double(tmp);
            ind = ind + 1;
        elseif rem(ind,7) == 4
            Left(str_ind,:) = str2double(tmp);
            ind = ind + 1;
        elseif rem(ind,7) == 5
            Top(str_ind,:) = str2double(tmp);
            ind = ind + 1;
        elseif rem(ind,7) == 6
            Width(str_ind,:) = str2double(tmp);
            ind = ind + 1;
        else
            Height(str_ind,:) = str2double(tmp);
            ind = ind + 1;
            str_ind = str_ind + 1;
        end
        tmp = fscanf(fid,'%s',1);
    end

    fclose(fid);

    %Determine the image names within the file
    im_name = unique(Im_names);
    for i = 1:length(im_name)
        str_ind_find = strfind(im_name,imageStr{1,:});
        if ~isempty(str_ind_find)
            str_ind2 = i;
            break
        end
    end
    im_ind = find(strcmp(im_name{str_ind2,:},Im_names));
    ImROIs.Left = Left(im_ind,:);
    ImROIs.Top = Top(im_ind,:);
    ImROIs.Width = Width(im_ind,:);
    ImROIs.Height = Height(im_ind,:);
    radii = ImROIs.Width/2;
    centers = [(ImROIs.Left + (ImROIs.Width/2)),(ImROIs.Top + (ImROIs.Width/2))];
    hold on
    ROI_list = cell(length(im_ind),1);
    for j = 1:length(im_ind)
        hCirc = viscircles(centers(j,:),radii(j,:));
        CircData = get(hCirc,'Children');
        x = CircData.XData;
        x = round(x);
        y = CircData.YData;
        y = round(y);
        y(isnan(x)) = [];
        x(isnan(x)) = [];
        x(isnan(y)) = [];
        y(isnan(y)) = [];
        handles.Process.ROIpos{j,:} = [x',y'];

        ROI_list{j,:} = ['ROI',num2str(j)];
        [height,width] = size(handles.Data.imageStack(1).data);

        [meshX, meshY] = meshgrid(1:width, 1:height);
        ROIimage_tmp = zeros(width,height);
        CheckMatrix = (centers(j,1) - meshX).^2 + (centers(j,2)-meshY).^2;
        idx = find (CheckMatrix<= radii(j,:).^2);
        ROIimage_tmp(idx) = 1;
        handles.Process.ROIimage{j,:} = ROIimage_tmp;


    end
    hold off
    set(handles.ROIList,'String',ROI_list);
    handles.Process.ROIlabel = ROI_list;
    set(handles.axes1,'NextPlot','replacechildren');
    imagesc(handles.Current.Image,handles.Current.clims);

    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);
    guidata(hObject,handles);
end


% --------------------------------------------------------------------
function Untitled_1_Callback(hObject, eventdata, handles)
% hObject    handle to Untitled_1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --------------------------------------------------------------------
function SpltAlignMenu_Callback(hObject, eventdata, handles)
% hObject    handle to SpltAlignMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
SplitAndAlignImages_App(get(gcf,'Position'))


% --------------------------------------------------------------------
function SaveFilterMenu_Callback(hObject, eventdata, handles)
% hObject    handle to SaveFilterMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
if isfield(handles.Process,'filterStack')
    if ~isempty(handles.Process.filterStack)

        [fname, pname] = uiputfile('*.tif','Save Filtered Image Stack',[handles.Data.pathName, handles.Data.fileName(1:end-4), '_filtered.tif']);

        if fname ~=0
            for i = 1:handles.Data.nImages
                imwrite(uint16(handles.Process.filterStack(i).data),fullfile(pname,fname),'WriteMode','append');
            end

        end
    end
end


% --------------------------------------------------------------------
function BatchRetrackMenu_Callback(hObject, eventdata, handles)
% hObject    handle to BatchRetrackMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
defPar(1) = str2double(get(handles.thresholdEdit,'String'));
defPar(2) = str2double(get(handles.windowEdit,'String'));

defPar(3) = str2double(get(handles.jumpEdit,'String'));
defPar(4) = str2double(get(handles.shTrackEdit,'String'));
defPar(5) = str2double(get(handles.gapsCheck,'String'));

defaults = {num2str(defPar(1)), num2str(defPar(2)), ...
    num2str(defPar(3)), num2str(defPar(4)), num2str(defPar(5))};
prompt = {'Threshold (0 = No Particle identification)',...
    'Window Size (0 = No Particle identification)',...
    'Maximum Jump (0 = Keep existing value)',...
    'Shortest Track(0 = Keep existing value)',...
    'Gaps to close(0 = Keep existing value)'};
dlgtitle = 'Parameters for Batch Tracking';
AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);
if isempty(AnalysisParam)
    return
end

if isfield(handles,'Data')
    if isfield(handles.Data,'pathName')

        curdir = pwd;
        try cd(handles.Data.pathName);
        catch
        end
    end
end
hpass = str2double(get(handles.hpEdit,'String'));

set(handles.StatusText,'String','Retracking data files...');
drawnow;

[handles.Profiles,handles.curProfileID] = QuantiTrack_ReTrack(hpass,str2double(AnalysisParam{1}),str2double(AnalysisParam{2}),...
    str2double(AnalysisParam{3}),str2double(AnalysisParam{4}),...
    str2double(AnalysisParam{5}),...
    handles.useParallel,handles.Profiles,handles.curProfileID,handles.figure1);
Profiles = handles.Profiles;
lastProfile = handles.curProfileID;
QT_location = getQuantiTrackLoc();



save(fullfile(QT_location,'QuantiTrack_localDefaults.mat'), 'Profiles','lastProfile');

if isfield(handles,'Data')
    if isfield(handles.Data,'pathName')

        cd(curdir);
    end
end
set(handles.StatusText,'String','Retracking data files...Done');
drawnow;
guidata(hObject,handles);


% --------------------------------------------------------------------
function NminCalcMenu_Callback(hObject, eventdata, handles)
% hObject    handle to NminCalcMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

CalcNmin_App(get(gcf,'Position'));


% --- Executes on button press in CopyROI.
function CopyROI_Callback(hObject, eventdata, handles)
% hObject    handle to CopyROI (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%Determine state of buttons
showPart_select = get(handles.showParticles,'Value');
showPart_enable = get(handles.showParticles,'Enable');

% Disable the options to visualize localized particles
set(handles.showParticles, 'Value', 0);
set(handles.showParticles, 'Enable', 'off');

% Disable the ROI buttons
set(handles.roiButton, 'Enable', 'off');
%get the current state of the other ROI buttons
ROIrem_enable = get(handles.roiRemovePush,'Enable');
ROIname_enable = get(handles.roiNamePush,'Enable');

set(handles.roiRemovePush,'Enable','off');
set(handles.roiNamePush,'Enable','off');

TrackPop_enable = get(handles.showTracks,'Enable');
% Disable the otpions to visualize hand checked tracks
set(handles.TrackPopUp, 'Enable', 'off');

showTrack_select = get(handles.showTracks,'Value');
showTrack_enable = get(handles.showTracks,'Enable');
% Disable the options to visualize the tracks
set(handles.showTracks, 'Value', 0);
set(handles.showTracks, 'Enable', 'off');
delete(findobj(gca,'Color','g'));

% Ask if you want to load a reference image for selecting the ROI
if ~isfield(handles.Process,'RefImage') || isempty(handles.Process.RefImage)
    answer = questdlg('Do you want to open a reference image');
else
    answer = 'Yes';
end

switch answer
    case 'Yes'
        %Open the reference image
        if ~isfield(handles.Process,'RefImage') || isempty(handles.Process.RefImage)
            title_str = 'Open Reference Image';
            if ~ispc; menu(title_str,'OK'); end
            [fileName, pathName]= ...
                uigetfile ('.tif','Open Reference Image', handles.Data.pathName);
            if fileName == 0
                set(handles.roiButton, 'Enable', 'on');
                return
            else
                [StackRef_stack, nImages] = TIFread([pathName, fileName]);
                RefDesc = 'Sum of Other';
                changeDesc_flag = 1;
            end

        else
            StackRef_stack(1).data = handles.Process.RefImage;
            nImages = 1;
            RefDesc = get(handles.RefImageDescription,'String');
            changeDesc_flag = 0;
        end


    case 'No'
        %Calculate average projection of the images
        if get(handles.imagePopup,'Value') == 1
            StackRef_stack = handles.Data.imageStack;
            nImages = handles.Data.nImages;
            RefDesc = 'Sum of Original';
            changeDesc_flag = 1;

        else
            StackRef_stack = handles.Process.filterStack;
            nImages = handles.Data.nImages;
            RefDesc = 'Sum of Filtered';
            changeDesc_flag = 1;

        end


    case 'Cancel'
        % Enable the ROI button

        set(handles.roiButton, 'Enable', 'on');
        return

end
for imgIx = 1:nImages
    StackRef(:,:,imgIx) = double(StackRef_stack(imgIx).data);
end
if ~isfield(handles.Process,'RefImage') || isempty(handles.Process.RefImage)
    answer = questdlg('What type of projection do you want to use for the Reference Image','Projection Type','Sum','Maximum','Sum');
else
    answer = 'Sum';
end

switch answer
    case 'Sum'
        SumImage = sum(StackRef,3);

    case 'Maximum'
        SumImage = max(StackRef,[],3);
        if changeDesc_flag == 1
            RefDesc = ['Max', RefDesc(4:end)];
        end

end
set(handles.RefImageDescription,'String',RefDesc);


%Plot average projection of the stack
% if strcmp(answer,'No')
%     if max(max(SumImage))/min(min(SumImage(SumImage > 0))) > 6
%         projlims = [min(min(SumImage(SumImage > 0))) max(max(SumImage))];
%     elseif max(max(SumImage))/min(min(SumImage(SumImage > 0))) > 4
%         projlims = [min(min(SumImage(SumImage > 0))) max(max(SumImage))];
%     else
%         projlims = [min(min(SumImage(SumImage > 0))) max(max(SumImage))];
%     end
% else
projlims = [min(min(SumImage(SumImage > 0))) max(max(SumImage))];
% end

if isfield(handles.Analysis,'HistD')||isfield(handles.Analysis,'BoundF')
    rmDataAns = questdlg('Analysis data already exists that will be removed if you specify a new ROI. Proceed?','Existing Data');
    switch rmDataAns
        case 'Yes'
            handles.Analysis = [];
        case 'No'
            return
    end


end


%Plot average projection of the stack
set(handles.axes1,'NextPlot','replacechildren');
imagesc(SumImage, projlims);

if isfield(handles.Process,'ROIpos')
    nROIs = length(handles.Process.ROIpos);
    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);

else
    nROIs = 0;
end
set(handles.StatusText,'String','Select the center of the new ROI');
drawnow;

ROI_sel = get(handles.ROIList,'Value');

ROI_pos = handles.Process.ROIpos{ROI_sel};
ROI_pos_cent_old = mean(ROI_pos);
ROI_pos_rel = ROI_pos - repmat(mean(ROI_pos),size(ROI_pos,1),1);


hPoint = drawpoint(handles.axes1);
newPos = hPoint.Position;

delete(hPoint);
dist_Trans = newPos - ROI_pos_cent_old;
ROI_pos_new = ROI_pos_rel + repmat(newPos,size(ROI_pos_rel,1),1);
mask_ind = find(handles.Process.ROIimage{ROI_sel,:} == 1);
mask_ind_new = mask_ind + round(dist_Trans(2))+round(dist_Trans(1))*size(handles.Process.ROIimage{ROI_sel,:},1);

if min(mask_ind_new(:)) < 1 || max(mask_ind_new(:)) > numel(handles.Process.ROIimage{ROI_sel,:})
    errordlg('New ROI is too close to the image edge','Invalid ROI placement');
else
    ROI_label_def = {['ROI ' num2str(nROIs+1)]};
    ROI_label = inputdlg('Create a label for the new ROI:','ROI label',1,ROI_label_def);

    if ~isempty(ROI_label)
        ROI_list = get(handles.ROIList,'String');
        if isempty(ROI_list)
            ROI_list = cell(1);
            ROI_list{1,:} = ROI_label{1,:};
        else
            ROI_list{nROIs+1,:} = ROI_label{1,:};
        end
        set(handles.ROIList,'String',ROI_list);

        handles.Process.ROIpos{nROIs+1,:} = ROI_pos_new;

        handles.Process.ROIimage{nROIs+1,:} = false(size(handles.Process.ROIimage{ROI_sel,:}));


        handles.Process.ROIimage{nROIs+1,:}(mask_ind_new) = 1;

        handles.Process.ROIlabel = get(handles.ROIList,'String');



        if size(handles.Process.ROIpos,2) > 1
            ROI = handles.Process.ROIpos(:,handles.Current.Ix);
        else
            ROI = handles.Process.ROIpos(:,1);
        end
        plotROI(ROI);

        drawnow;
        %Add classes if desired
        if isempty(handles.Process.ROIClass)

            AddClassAns = questdlg('Do you want to separate the ROIs into 2 or more classifications?', 'Classify ROIs','Yes','No','Cancel','No');
            if strcmp(AddClassAns,'Cancel')
                delete(hPoly);
                set(handles.roiButton, 'Enable', 'on');
                set(handles.roiRemovePush,'Enable',ROIrem_enable);
                set(handles.roiNamePush,'Enable',ROIname_enable);
            elseif strcmp(AddClassAns,'No')
                handles.Process.ROIClass = {0};
            else
                ClassName = inputdlg('Specify the name of the new class:','New Classification',1,{'Nucleus'});
                handles.Process.ROIClass = cell(size(handles.Process.ROIpos));
                handles.Process.ROIClass{end,:} = ClassName(1);
                handles.Process.AllROIClasses = ClassName(1);
                set(handles.ROIClassCur_text,'String',ClassName{1});
                set(handles.ChangeROIClass,'Enable','on');
            end
        elseif iscell(handles.Process.ROIClass{1,:})
            ROIstring = handles.Process.AllROIClasses;
            ROIstring{end+1,1} = 'New...';
            ROIidx = ROIClassChooseDlg(ROIstring);
            if ROIidx < size(ROIstring,1)
                handles.Process.ROIClass{end+1,:} = ROIstring{ROIidx,:};
            else
                ClassName = inputdlg('Specify the name of the new class:','New Classification',1,{'Nucleus'});
                %Need to verify that it is really new
                isnew = 1;
                for i = 1:size(handles.Process.AllROIClasses,1)
                    if strcmpi(ClassName{1},handles.Process.AllROIClasses{i,:})
                        isnew = 0;
                        break;
                    end
                end
                if isnew == 1
                    handles.Process.AllROIClasses{end+1,:} = ClassName{1};
                    handles.Process.ROIClass{end+1,:} = ClassName{1};
                else
                    handles.Process.ROIClass{end+1,:} = handles.Process.AllROIClasses{i,:};
                end


            end
            set(handles.ROIClassCur_text,'String',handles.Process.ROIClass{end,:});
            set(handles.ChangeROIClass,'Enable','on');
        else
            set(handles.ROIClassCur_text,'String','Not defined');
            set(handles.ChangeROIClass,'Enable','on');
        end
        set(handles.axes1,'NextPlot','replacechildren');
        imagesc(handles.Current.Image, handles.Current.clims);
        if size(handles.Process.ROIpos,2) > 1
            ROI = handles.Process.ROIpos(:,handles.Current.Ix);
        else
            ROI = handles.Process.ROIpos(:,1);
        end
        plotROI(ROI);

        %Reassign Particle, Centroid & Tracking data
        if isfield(handles.Tracking,'Particles')
            handles.Tracking.Particles = InsideROIcheck2(handles.Tracking.Particles,handles.Process.ROIimage,0);
        end

        if isfield(handles.Tracking,'Centroids')
            handles.Tracking.Centroids = InsideROIcheck2(handles.Tracking.Centroids,handles.Process.ROIimage,0);
        end

        if isfield(handles.Tracking,'Tracks')
            handles.Tracking.Tracks = InsideROIcheck2(handles.Tracking.Tracks,handles.Process.ROIimage,0);
        end

        if isfield(handles.Tracking,'CheckTracks')
            handles.Tracking.CheckTracks = InsideROIcheck2(handles.Tracking.CheckTracks,handles.Process.ROIimage,0);
        end

        if isfield(handles.Tracking,'CheckParticles')
            handles.Tracking.CheckParticles = InsideROIcheck2(handles.Tracking.CheckParticles,handles.Process.ROIimage,0);
        end

        if isfield(handles,'PreAnalysis')
            if isfield(handles.PreAnalysis,'Tracks_um')
                pixelSize = handles.Parameters.Acquisition.pixelSize;

                fileName = [handles.Data.pathName,handles.Data.fileName];
                if isfield(handles.Tracking,'CheckTracks')
                    if size(handles.Tracking.CheckTracks,1) == size(handles.PreAnalysis.Tracks_um,1)
                        handles.PreAnalysis.Tracks_um(:,5) = handles.Tracking.CheckTracks(:,5);
                    else
                        [Tracks_um, NParticles, IntensityHist] = preProcess_noGUI(handles.Tracking.CheckTracks,handles.Data.imageStack,...
                            handles.Tracking.CheckParticles, pixelSize, handles.Data.nImages, fileName,handles.Process.ROIpos);
                        handles.PreAnalysis.Tracks_um = Tracks_um;
                        handles.PreAnalysis.NParticles = NParticles;
                        handles.PreAnalysis.IntensityHist = IntensityHist;
                    end
                else
                    if size(handles.Tracking.Tracks,1) == size(handles.PreAnalysis.Tracks_um,1)
                        handles.PreAnalysis.Tracks_um(:,5) = handles.Tracking.Tracks(:,5);
                    else
                        [Tracks_um, NParticles, IntensityHist] = preProcess_noGUI(handles.Tracking.Tracks,handles.Data.imageStack,...
                            handles.Tracking.Particles, pixelSize, handles.Data.nImages, fileName,handles.Process.ROIpos);
                        handles.PreAnalysis.Tracks_um = Tracks_um;
                        handles.PreAnalysis.NParticles = NParticles;
                        handles.PreAnalysis.IntensityHist = IntensityHist;
                    end
                end
            end
        end
    end
end

% Enable the ROI buttons
set(handles.roiButton, 'Enable', 'on');
set(handles.roiRemovePush,'Enable','on');
set(handles.roiNamePush,'Enable','on');
set(handles.CopyROI,'Enable','on');

set(handles.showParticles, 'Enable', showPart_enable);
set(handles.showParticles,'Value',showPart_select);

set(handles.showTracks, 'Enable', showTrack_enable);
set(handles.showTracks,'Value',showTrack_select);

set(handles.showTracks,'Enable',TrackPop_enable);
if showPart_select == 1
    if handles.isFitPSF
        plotParticle(handles.Tracking.Particles, handles.Current.Ix, ...
            handles.isFitPSF);
    else
        plotParticle(handles.Tracking.Centroids, handles.Current.Ix, ...
            handles.isFitPSF);
    end
end

if showTrack_select == 1
    plotTracks(handles.Current.Tracks, handles.Current.Ix);
end

set(handles.StatusText,'String','');
drawnow;


% Update handles structure
guidata(hObject, handles);


% --------------------------------------------------------------------
function Photobleach_merge_Callback(hObject, eventdata, handles)
% hObject    handle to Photobleach_merge (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
PhotoBleachCells;

% --------------------------------------------------------------------
function BleachCompare_Callback(hObject, eventdata, handles)
% hObject    handle to BleachCompare (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
compareBleaching;


% --- Executes on button press in ChangeROIClass.
function ChangeROIClass_Callback(hObject, eventdata, handles)
% hObject    handle to ChangeROIClass (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% if isempty(handles.Process.ROIClass) || (~isempty(handles.Process.ROIClass{1,:}) && handles.Process.ROIClass{1,:}{1}(1) == 0)
%     ReallyAdd = questdlg('No classifications exist for current dataset, Do you want to add them?','Add Classifications','OK', 'Cancel','Cancel');
% 
% else
%     ReallyAdd = 'OK';
% end

% if strcmp(ReallyAdd,'OK')



curSel = get(handles.ROIList,'Value');
if isempty(handles.Process.ROIClass) || (~isempty(handles.Process.ROIClass{1,:}) && ~iscell(handles.Process.ROIClass{1,:}))
    handles.Process.ROIClass = cell(size(handles.Process.ROIimage,1),1);
    ClassName = inputdlg('Specify the name of the new class:','New Classification',1,{'Nucleus'});
    if strcmp(ClassName,'Cancel')
        return;
    end
    handles.Process.ROIClass{curSel,1} = ClassName(1);

    handles.Process.AllROIClasses = ClassName(1);
    set(handles.ROIClassCur_text,'String',ClassName{1});
else
    ROIstring = handles.Process.AllROIClasses;
    ROIstring{end+1,1} = 'New...';
    ButPos = get(hObject,'Position');
    figPos = get(gcf,'Position');
    % XYPos(1) = (figPos(1) + ButPos(1)*figPos(3));
    % XYPos(2) = (figPos(2) + ButPos(2)*figPos(4));
    ROIidx = ROIClassChooseDlg(ROIstring);
    if ROIidx < size(ROIstring,1)
        handles.Process.ROIClass{curSel,:} = ROIstring(ROIidx,:);
    else
        ClassName = inputdlg('Specify the name of the new class:','New Classification',1,{'Nucleus'});
        handles.Process.ROIClass{curSel,:} = ClassName(1);
        %Need to verify that it is actually new
        isnew = 1;
        for i = 1:size(handles.Process.AllROIClasses,1)
            if strcmpi(ClassName{1},handles.Process.AllROIClasses{i,:})
                isnew = 0;
                break;
            end
        end
        if isnew == 1
            handles.Process.AllROIClasses{end+1,:} = ClassName{1};
        else

            handles.Process.ROIClass{curSel,:} = handles.Process.AllROIClasses(i,:);

        end
    end
end

set(handles.ROIClassCur_text,'String',handles.Process.ROIClass{curSel,1});
guidata(hObject,handles);
% end



% --------------------------------------------------------------------
function DiffCoeffMerge_Callback(hObject, eventdata, handles)
% hObject    handle to DiffCoeffMerge (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


if isfield(handles, 'Data')
    title_str = 'Select tracking files or table to analyze diffusion coefficients';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select tracking files or table to analyze diffusion coefficients',...
        [handles.Data.pathName, handles.Data.fileName],'MultiSelect','on');
else
    title_str = 'Select tracking files or table to analyze diffusion coefficients';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select tracking files or table to analyze diffusion coefficients',...
        'MultiSelect','on');
end
if ~iscell(FileNames)
    fnames_tmp{1,:} = FileNames;
    FileNames = fnames_tmp;
    
end
if FileNames{1} == 0
    return;
end

defPar(1) = -2.5;
defPar(2) = 1.1;
defPar(3) = 25;
defPar(4) = handles.Parameters.Acquisition.frameTime;
defPar(5) = 100;
defPar(6) = 6;



% Get a dialog input to set the parameters;

defaults = {'auto', 'auto', ...
    num2str(defPar(3)), num2str(defPar(4)), num2str(defPar(5)),num2str(defPar(6))};
prompt = {'min. log10(D) [um2/s] (auto - autoscale)',...
    'max. log10(D) [um2/s] (auto - autoscale)',...
    'Number of Bins',...
    'Frame Time (s)'...
    'Max. Frame to Analyze MSD'...
    'Minimum track length (pts)'};

dlgtitle = 'Parameters for histogram of logD';
AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);
if isempty(AnalysisParam)
    return;
end
DiffCoeffMerge_App(PathName,FileNames, AnalysisParam,get(gcf,'Position'));



% --------------------------------------------------------------------
function ResBoxplots_Callback(hObject, eventdata, handles)
% hObject    handle to ResBoxplots (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
title_str = 'Select the Residence time analysis files that you want to compare';
if ~ispc; menu(title_str,'OK'); end
[process_files,pnames] = uigetfile('*.mat','Select the Residence time analysis files that you want to compare','','MultiSelect','on');

if ~iscell(process_files)
    process_files = {process_files};
end
if process_files{1} ~= 0
    ResLabels = cell(length(process_files),1);
    ResLabels_all = [];
    allResTimes = [];
    for i = 1:length(process_files)
        clear curResLabels;
        def_name = {''};
        prompt = ['Enter the label for the file: ', process_files{i}];
        dlgTitle = 'Enter Labels';
        ResLabel1 = inputdlg(prompt,dlgTitle,1,def_name);
        ResLabels{i} = ResLabel1{1};
        IN = load(fullfile(pnames,process_files{i}));
        resHist = IN.Results.Hist.Res_PB(:,1:2);
        resHist(:,2) = resHist(:,2)*(resHist(2,1) - resHist(1,1));
        nTracks = IN.Results.totalTracks;
        resHist(:,2) = round(nTracks*resHist(:,2));
        curResTimes = [];
        for j = 1:size(resHist,1)
            curPoint = ones(resHist(j,2),1);
            curPoint = curPoint.*resHist(j,1);
            curResTimes = [curResTimes;curPoint];
        end
        for j = 1:size(curResTimes,1)
            curResLabels{j,1} = ResLabels{i};
        end
        allResTimes = [allResTimes;curResTimes];
        ResLabels_all = [ResLabels_all;curResLabels];
    end
    figure; boxplot(allResTimes,ResLabels_all);
    ylabel('Residence Time (s)');


end


% --- Executes on button press in StandardROIbutton.
function StandardROIbutton_Callback(hObject, eventdata, handles)
% hObject    handle to StandardROIbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%Determine state of buttons
showPart_select = get(handles.showParticles,'Value');
showPart_enable = get(handles.showParticles,'Enable');

% Disable the options to visualize localized particles
set(handles.showParticles, 'Value', 0);
set(handles.showParticles, 'Enable', 'off');

% Disable the ROI buttons
set(handles.roiButton, 'Enable', 'off');
%get the current state of the other ROI buttons
ROIrem_enable = get(handles.roiRemovePush,'Enable');
ROIname_enable = get(handles.roiNamePush,'Enable');
ROIcopy_enable = get(handles.CopyROI,'Enable');


set(handles.roiRemovePush,'Enable','off');
set(handles.roiNamePush,'Enable','off');

TrackPop_enable = get(handles.showTracks,'Enable');
% Disable the otpions to visualize hand checked tracks
set(handles.TrackPopUp, 'Enable', 'off');

showTrack_select = get(handles.showTracks,'Value');
showTrack_enable = get(handles.showTracks,'Enable');

% Disable the options to visualize the tracks
set(handles.showTracks, 'Value', 0);
set(handles.showTracks, 'Enable', 'off');
delete(findobj(gca,'Color','g'));

% Ask if you want to load a reference image for selecting the ROI
if ~isfield(handles.Process,'RefImage') || isempty(handles.Process.RefImage)
    answer = questdlg('Do you want to open a reference image');
else
    answer = 'Yes';
end

switch answer
    case 'Yes'
        %Open the reference image
        if ~isfield(handles.Process,'RefImage') || isempty(handles.Process.RefImage)
            title_str = 'Open Reference Image';
            if ~ispc; menu(title_str,'OK'); end
            [fileName, pathName]= ...
                uigetfile ('.tif','Open Reference Image', handles.Data.pathName);
            if fileName == 0
                set(handles.roiButton, 'Enable', 'on');
                return
            else
                [StackRef_stack, nImages] = TIFread([pathName, fileName]);
                RefDesc = 'Sum of Other';
                changeDesc_flag = 1;
            end




        else
            StackRef_stack(1).data = handles.Process.RefImage;
            nImages = 1;
            RefDesc = get(handles.RefImageDescription,'String');
            changeDesc_flag = 0;
        end


    case 'No'
        %Calculate average projection of the images
        if get(handles.imagePopup,'Value') == 1
            StackRef_stack = handles.Data.imageStack;
            nImages = handles.Data.nImages;
            RefDesc = 'Sum of Original';
            changeDesc_flag = 1;

        else
            StackRef_stack = handles.Process.filterStack;
            nImages = handles.Data.nImages;
            RefDesc = 'Sum of Filtered';
            changeDesc_flag = 1;
        end


    case 'Cancel'
        % Enable the ROI button

        set(handles.roiButton, 'Enable', 'on');
        return

end
for imgIx = 1:nImages
    StackRef(:,:,imgIx) = double(StackRef_stack(imgIx).data);
end
if ~isfield(handles.Process,'RefImage') || isempty(handles.Process.RefImage)
    answer = questdlg('What type of projection do you want to use for the Reference Image','Projection Type','Sum','Maximum','Sum');
else
    answer = 'Sum';
end

switch answer
    case 'Sum'
        SumImage = sum(StackRef,3);

    case 'Maximum'
        SumImage = max(StackRef,[],3);
        if changeDesc_flag == 1
            RefDesc = ['Max', RefDesc(4:end)];
        end

end
set(handles.RefImageDescription,'String',RefDesc);

projlims = [min(min(SumImage(SumImage > 0))) max(max(SumImage))];

set(handles.axes1,'NextPlot','replacechildren');
imagesc(SumImage, projlims);

%determine if the ROI type and size have been set
if isfield(handles.Parameters,'StandardROI')
    ROItype = handles.Parameters.StandardROI.ROItype;
    ROIsize = handles.Parameters.StandardROI.ROIsize;

    hSetROIParam = SetROIParamGUI(ROItype,ROIsize);
else
    hSetROIParam = SetROIParamGUI();
end

waitfor(hSetROIParam);
handles.Parameters.StandardROI.ROItype = getappdata(0,'ROItype');
handles.Parameters.StandardROI.ROIsize = getappdata(0,'ROIsize');

if isfield(handles.Analysis,'HistD')||isfield(handles.Analysis,'BoundF')
    rmDataAns = questdlg('Analysis data already exists that will be removed if you specify a new ROI. Proceed?','Existing Data');
    switch rmDataAns
        case 'Yes'
            handles.Analysis = [];
        case 'No'
            return
    end

end




if isfield(handles.Process,'ROIpos')
    nROIs = length(handles.Process.ROIpos);
    if size(handles.Process.ROIpos,2) > 1
        ROI = handles.Process.ROIpos(:,handles.Current.Ix);
    else
        ROI = handles.Process.ROIpos(:,1);
    end
    plotROI(ROI);

else
    nROIs = 0;
end
set(handles.StatusText,'String','Select the center of the new ROI');
drawnow;

hPoint = drawpoint(handles.axes1);

newPos = hPoint.Position;
delete(hPoint);

%Generate a default ROI centered at the selected point
newROIim = false(size(handles.Data.imageStack(1).data));

if handles.Parameters.StandardROI.ROItype == 1
    x1 = -handles.Parameters.StandardROI.ROIsize/2:0.1:handles.Parameters.StandardROI.ROIsize/2;
    x2 = -1*x1;

    y1 = sqrt((handles.Parameters.StandardROI.ROIsize/2)^2 - x1.^2);
    y2 = -1*y1;
    x = [x1'; x2'];

    y = [y1';y2'];
    x(end) = [];
    y(end) = [];
    x = x + newPos(1);
    y = y + newPos(2);



else
    x = [-handles.Parameters.StandardROI.ROIsize/2;  handles.Parameters.StandardROI.ROIsize/2; ...
        handles.Parameters.StandardROI.ROIsize/2; -handles.Parameters.StandardROI.ROIsize/2];
    y = [-handles.Parameters.StandardROI.ROIsize/2;  -handles.Parameters.StandardROI.ROIsize/2; ...
        handles.Parameters.StandardROI.ROIsize/2; handles.Parameters.StandardROI.ROIsize/2];

    x = x + newPos(1);
    y = y + newPos(2);



end
if min(x) < 1 || min(y) < 1 || max(x) > handles.Data.imageStack(1).width || max(y) > handles.Data.imageStack(1).height
    errordlg('New ROI is too close to the image edge','Invalid ROI placement');
    set(handles.roiRemovePush,'Enable',ROIrem_enable);
    set(handles.roiNamePush,'Enable',ROIname_enable);
    set(handles.CopyROI,'Enable',ROIcopy_enable);
else
    if handles.Parameters.StandardROI.ROItype == 1
        for i = round(min(x)):round(max(x))
            for j = round(min(y)):round(max(y))
                if sqrt((i - newPos(1)).^2 + (j - newPos(2)).^2) <= handles.Parameters.StandardROI.ROIsize/2
                    newROIim(j,i) = 1;
                end
            end
        end
    else
        for i = round(min(x)):round(max(x))
            for j = round(min(y)):round(max(y))
                newROIim(j,i) = 1;
            end
        end
    end
    ROI_label_def = {['ROI ' num2str(nROIs+1)]};
    ROI_label = inputdlg('Create a label for the new ROI:','ROI label',1,ROI_label_def);

    if ~isempty(ROI_label)
        ROI_list = get(handles.ROIList,'String');
        if isempty(ROI_list)
            ROI_list = cell(1);
            ROI_list{1,:} = ROI_label{1,:};
        else
            ROI_list{nROIs+1,:} = ROI_label{1,:};
        end
        set(handles.ROIList,'String',ROI_list);
        set(handles.ROIList,'Value',nROIs+1);

        handles.Process.ROIpos{nROIs+1,:} = [x,y];


        handles.Process.ROIimage{nROIs+1,:} = newROIim;
        handles.Process.ROIlabel = get(handles.ROIList,'String');
        if size(handles.Process.ROIpos,2) > 1
            ROI = handles.Process.ROIpos(:,handles.Current.Ix);
        else
            ROI = handles.Process.ROIpos(:,1);
        end
        plotROI(ROI);
        drawnow;
        handles.Process.RefImage = SumImage;
        set(handles.RemRefImage,'Enable','on');
        %Add classes if desired
        if isempty(handles.Process.ROIClass)

            AddClassAns = questdlg('Do you want to separate the ROIs into 2 or more classifications?', 'Classify ROIs','Yes','No','Cancel','No');
            if strcmp(AddClassAns,'Cancel')

                set(handles.roiButton, 'Enable', 'on');
                set(handles.roiRemovePush,'Enable',ROIrem_enable);
                set(handles.roiNamePush,'Enable',ROIname_enable);
            elseif strcmp(AddClassAns,'No')
                handles.Process.ROIClass = {0};
            else
                ClassName = inputdlg('Specify the name of the new class:','New Classification',1,{'Nucleus'});
                handles.Process.ROIClass = cell(size(handles.Process.ROIpos));
                handles.Process.ROIClass{end,:} = ClassName(1);
                handles.Process.AllROIClasses = ClassName(1);
                set(handles.ROIClassCur_text,'String',ClassName{1});
                set(handles.ChangeROIClass,'Enable','on');
            end
        elseif iscell(handles.Process.ROIClass{1,:})
            ROIstring = handles.Process.AllROIClasses;
            ROIstring{end+1,1} = 'New...';
            ROIidx = ROIClassChooseDlg(ROIstring);
            if ROIidx < size(ROIstring,1)
                handles.Process.ROIClass{end+1,:} = ROIstring{ROIidx,:};
            else
                ClassName = inputdlg('Specify the name of the new class:','New Classification',1,{'Nucleus'});
                %Need to verify that it is really new
                isnew = 1;
                for i = 1:size(handles.Process.AllROIClasses,1)
                    if strcmpi(ClassName{1},handles.Process.AllROIClasses{i,:})
                        isnew = 0;
                        break;
                    end
                end
                if isnew == 1
                    handles.Process.AllROIClasses{end+1,:} = ClassName{1};
                    handles.Process.ROIClass{end+1,:} = ClassName{1};
                else
                    handles.Process.ROIClass{end+1,:} = handles.Process.AllROIClasses{i,:};
                end


            end
            set(handles.ROIClassCur_text,'String',handles.Process.ROIClass{end,:});
            set(handles.ChangeROIClass,'Enable','on');
        else
            set(handles.ROIClassCur_text,'String','Not defined');
            set(handles.ChangeROIClass,'Enable','on');
        end
        set(handles.axes1,'NextPlot','replacechildren');
        imagesc(handles.Current.Image, handles.Current.clims);

        if size(handles.Process.ROIpos,2) > 1
            ROI = handles.Process.ROIpos(:,handles.Current.Ix);
        else
            ROI = handles.Process.ROIpos(:,1);
        end
        plotROI(ROI);
        set(handles.CopyROI,'Enable','on');
        set(handles.roiRemovePush,'Enable','on');
        set(handles.roiNamePush,'Enable','on');
        set(handles.CopyROI,'Enable','on');

    else
        set(handles.roiRemovePush,'Enable',ROIrem_enable);
        set(handles.roiNamePush,'Enable',ROIname_enable);
        set(handles.CopyROI,'Enable',ROIcopy_enable);
    end
end
set(handles.StatusText,'String','');
drawnow;

set(handles.roiButton, 'Enable', 'on');

guidata(hObject,handles);


% --- Executes on button press in RemRefImage.
function RemRefImage_Callback(hObject, eventdata, handles)
% hObject    handle to RemRefImage (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
handles.Process = rmfield(handles.Process,'RefImage');
if isfield(handles.Process,'RefImageLims')
    handles.Process = rmfield(handles.Process,'RefImageLims');
end

set(hObject,'Enable','off');
set(handles.RefImageDescription,'String','N/A');

guidata(hObject,handles);


% --------------------------------------------------------------------
function SaveMatNoImage_Callback(hObject, eventdata, handles)
% hObject    handle to SaveMatNoImage (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Assign .mat file where variables will be saved.
defName = [handles.Data.pathName, handles.Data.fileName];
SearchStr = '(.*)\.\w*';
defName = regexprep(defName, SearchStr, '$1');
FilterSpec = {'*.mat'};
[FileNameOut,PathNameOut] = uiputfile(FilterSpec,'Save Variables',defName);
if FileNameOut ~=0
    set(handles.StatusText,'String','Saving MAT file...');
    drawnow;
    Version = 1.0;

    Results.Data.fileName = handles.Data.fileName;
    Results.Data.pathName = handles.Data.pathName;
    Results.Data.nImages = handles.Data.nImages;
    Results.Data.clims = handles.Data.clims;
    Results.Data.MaxBrightnessStack = handles.Data.MaxBrightnessStack;
    Results.Parameters = handles.Parameters.Used;
    Results.Process.ROIClass = handles.Process.ROIClass;
    Results.Process.clims = handles.Process.clims;
    Results.Process.MaxBrightnessStack = handles.Process.MaxBrightnessStack;
    Results.Process.ROIpos = handles.Process.ROIpos;
    Results.Process.ROIimage = handles.Process.ROIimage;
    Results.Process.ROIlabel = handles.Process.ROIlabel;
    Results.Process.RefImage = handles.Process.RefImage;
    Results.Tracking = handles.Tracking;
    Results.Analysis = handles.Analysis;
    Results.PreAnalysis = handles.PreAnalysis;
    Results.isFitPSF = handles.isFitPSF;
    save([PathNameOut, FileNameOut], 'Version','Results', '-v7.3');
    set(handles.StatusText,'String','Saving MAT file...Done');
    drawnow;
end


% --------------------------------------------------------------------
function autoROImenu_Callback(hObject, eventdata, handles)
% hObject    handle to autoROImenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%Check if ROI data already exists
if isfield(handles.Process,'ROIpos')
    dlgout = questdlg('Existing ROI data will be overwritten, Continue?','Automatic ROIs','OK','Cancel','Cancel');
    if strcmp(dlgout,'Cancel')
        return
    end
end

%Check if the path is set
if isfield(handles.Data,'pathName') && ~isempty(handles.Data.pathName)
    defPath = handles.Data.pathName;
else
    defPath = pwd;
end


%Allow user to choose the reference image
title_str = 'Open Reference Image';
if ~ispc; menu(title_str,'OK'); end
[RefFile, RefPath] = uigetfile('*.tif','Open Reference Image',defPath);
if RefFile ~= 0
    set(handles.StatusText,'String','Reading Reference Image...');
    drawnow;
    [RefIm, nImRef] = TIFread(fullfile(RefPath,RefFile));
    set(handles.StatusText,'String','Locating ROIs...');
    drawnow;
    R = handles.Parameters.autoROI.ROIradius;
    currDisk = handles.Parameters.autoROI.morphRadius;
    WindowSz = handles.Parameters.autoROI.filtWindow ;
    Thresh = handles.Parameters.autoROI.indTH;
    th1 = handles.Parameters.autoROI.sumTH;

    [ROIpos, ROIimage,Cent,~,ROIimage_all,Thresh,th1,th2] =autoROIs_moving(RefIm,nImRef,R,WindowSz,currDisk,Thresh,th1,handles.useParallel);
    handles.Parameters.autoROI.sumTH = max(th1);
    handles.Parameters.autoROI.indTH = max(Thresh);

    if isempty(ROIpos)
        warndlg('No ROIs detected, so nothing has been added to the ROI list','No ROIs');
    else

        handles.Process.ROIpos = ROIpos;
        handles.Process.ROIimage = ROIimage;
        handles.Process.ROICentroid = Cent;
        handles.Process.autoROIparamUsed = [Thresh,th1,th2];
        handles.Process.ROIlabel = cell(size(ROIpos,1),1);
        for i = 1:size(ROIpos,1)
            d = num2str(i);

            handles.Process.ROIlabel{i,:} = ['ROI', d];
        end
        set(handles.ROIList,'String',handles.Process.ROIlabel);
        set(handles.ROIList,'Value',1);
        if size(handles.Process.ROIpos,2) > 1
            ROI = handles.Process.ROIpos(:,handles.Current.Ix);
        else
            ROI = handles.Process.ROIpos(:,1);
        end
        plotROI(ROI);
        set(handles.StatusText,'String','Locating ROIs...Done');
        set(handles.CopyROI,'Enable','on');
        set(handles.roiRemovePush,'Enable','on');
        set(handles.roiNamePush,'Enable','on');
        set(handles.ROIareas2clip_menu,'Enable','on');
        set(handles.ChangeROIClass,'Enable','on');
        for i = 1:size(ROIimage,1)
            for j = 1:size(ROIimage,2)
                handles.Process.ROIarea_px(i,j) = sum(sum(ROIimage{i,j}));
            end
        end
    end
    drawnow;

end


guidata(hObject,handles);


% --------------------------------------------------------------------
function ROITool_menu_Callback(hObject, eventdata, handles)
% hObject    handle to ROITool_menu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

ROI_GUI_App(handles.Profiles,handles.curProfileID,handles.useParallel);

% --------------------------------------------------------------------
function BatchTrack_menu_Callback(hObject, eventdata, handles)
% hObject    handle to BatchTrack_menu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%Set up the parameters for tracking and processing
lpass = str2double(get(handles.lpEdit,'String'));
hpass = str2double(get(handles.hpEdit,'String'));
defPar(1) = lpass;
defPar(2) = hpass;
defPar(3) = str2double(get(handles.thresholdEdit,'String'));
defPar(4) = str2double(get(handles.windowEdit,'String'));
defPar(5) = 1;
defPar(6) = str2double(get(handles.jumpEdit,'String'));
defPar(7) = str2double(get(handles.shTrackEdit,'String'));
defPar(8) = str2double(get(handles.gapsCheck,'String'));
defPar(9) = handles.Parameters.Acquisition.pixelSize;
defPar(10) = handles.Parameters.Acquisition.EmWavelength*1000;
defPar(11) = handles.Parameters.Acquisition.NA;
defPar(12) = handles.Parameters.Acquisition.frameTime;



defaults = {num2str(defPar(1)), num2str(defPar(2)), ...
    num2str(defPar(3)), num2str(defPar(4)), num2str(defPar(5)),...
    num2str(defPar(6)), num2str(defPar(7)), num2str(defPar(8)),...
    num2str(defPar(9)), num2str(defPar(10)), num2str(defPar(11)), num2str(defPar(12))};
prompt = {'Bandpass Lower Limit',...
    'Bandpass Upper Limit',...
    'Threshold',...
    'Window Size',...
    'Fit Gaussian',...
    'Maximum Jump',...
    'Shortest Track',...
    'Gaps to close',...
    'Pixel Size',...
    'Emission wavelength (nm)',...
    'Objective N.A.',....
    'Frame Interval (s)'};
dlgtitle = 'Parameters for Batch Tracking';
AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);
if isempty(AnalysisParam)
    return
end
handles.Parameters.Acquisition.pixelSize = str2double(AnalysisParam{9});
handles.Parameters.Acquisition.frameTime = str2double(AnalysisParam{12});

if isfield(handles,'Data')
    if isfield(handles.Data,'pathName')

        curdir = pwd;
        try cd(handles.Data.pathName);
        catch
            
        end
    end
end
lpass = str2double(AnalysisParam{1});
hpass = str2double(AnalysisParam{2});
threshold = str2double(AnalysisParam{3});
windowSz = str2double(AnalysisParam{4});
isFitPSF = str2double(AnalysisParam{5});
maxJump = str2double(AnalysisParam{6});
shTrack = str2double(AnalysisParam{7});
closeGaps = str2double(AnalysisParam{8}); 
pxSize = str2double(AnalysisParam{9});
frameInterval = str2double(AnalysisParam{12});
lambda = str2double(AnalysisParam{10})/1000;
NA = str2double(AnalysisParam{11});


[handles.Profiles,handles.curProfileID] = QuantiTrack_BatchTrack(lpass,hpass,...
    threshold,windowSz,...
    isFitPSF,maxJump,...
    shTrack,closeGaps,...
    pxSize,frameInterval,...
    lambda,NA,handles.useParallel,handles.Profiles,handles.curProfileID,...
    handles.figure1);

Profiles = handles.Profiles;
lastProfile = handles.curProfileID;
QT_location = getQuantiTrackLoc();

% Profiles(lastProfile).lastCellProtein = lastCellProtein;
% Profiles(lastProfile).lastCondition = lastCondition;
% Profiles(lastProfile).lastSession = lastSession;
% Profiles(lastProfile).lastName = lastName;

save(fullfile(QT_location,'QuantiTrack_localDefaults.mat'), 'Profiles','lastProfile');

if isfield(handles,'Data')
    if isfield(handles.Data,'pathName')

        cd(curdir);
    end
end
guidata(hObject,handles);


% --------------------------------------------------------------------
function ResTimeMerge_Histone_Callback(hObject, eventdata, handles)
% hObject    handle to ResTimeMerge_Histone (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

PB_type = questdlg('Which Photobleaching correction to use?','PB Correction Method', 'Histone Tracks','Number of Particles', 'None','Histone Tracks');
Profiles = handles.Profiles;
lastProfile = handles.curProfileID;


%Get the histone tracking files
if strcmp(PB_type, 'Histone Tracks')
    title_str = 'Select tracking files or table from Histones';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames_PB,PathName_PB] = uigetfile('.mat',...
        'Select tracking files or table from Histones',...
        [Profiles(lastProfile).trackingSaveDir, filesep], 'MultiSelect','on');
    PB_method = 1;
    if ~iscell(FileNames_PB)
        tmp{1,:} = FileNames_PB;
        FileNames_PB = tmp;

    end
    if FileNames_PB{1} == 0
        return
    end

elseif strcmp(PB_type, 'Number of Particles')
    FileNames_PB = [];
    PB_method = 2;
    PathName_PB = [];
else
    FileNames_PB = [];
    PB_method = 0;
    PathName_PB = [];
end
title_str = 'Select tracking files or table for the analysis of the residence time';
if ~ispc; menu(title_str,'OK'); end
[FileNames_TF,PathName_TF] = uigetfile('.mat',...
        'Select tracking files or table for the analysis of the residence time',...
        fullfile(Profiles(lastProfile).trackingSaveDir, Profiles(lastProfile).lastCellProtein), 'MultiSelect','on');

% if isfield(handles, 'Data')
%     [FileNames_TF,PathName_TF] = uigetfile('.mat',...
%         'Select tracking files or table for the analysis of the residence time',...
%         [handles.Data.pathName, handles.Data.fileName],'MultiSelect','on');
% else
%     [FileNames_TF,PathName_TF] = uigetfile('.mat',...
%         'Select tracking files or table for the analysis of the residence time',...
%         'MultiSelect','on');
% end

if ~iscell(FileNames_TF)
    tmp{1,:} = FileNames_TF;
    FileNames_TF = tmp;
end
if FileNames_TF{1} == 0
    return;
end

% Set the parameters for the analysis of the residence time;

if isfield(handles.Parameters, 'Used') && isfield(handles.Parameters.Used, 'Bound')

    defPar(1) = handles.Parameters.Used.Bound.ThreshL;
    defPar(2) = handles.Parameters.Used.Bound.ThreshH;
    defPar(3) = handles.Parameters.Used.Bound.minBoundFrames;
    if isfield(handles.Parameters.Used,'Acquisition')
        defPar(4) = handles.Parameters.Used.Acquisition.frameTime;
    else
        defPar(4) = handles.Parameters.Acquisition.frameTime;
    end


else
    defPar(1) = handles.Parameters.Bound.ThreshL;
    defPar(2) = handles.Parameters.Bound.ThreshH;
    defPar(3) = handles.Parameters.Bound.minBoundFrames;
    defPar(4) = handles.Parameters.Acquisition.frameTime;


end

defaults = {num2str(defPar(1)), num2str(defPar(2)), ...
    num2str(defPar(3)), num2str(defPar(4)), num2str(10)};
prompt = {'Maximum Jump between consecutive frames',...
    'Maximum end to end distance',...
    'Minimum length of bound tracks',...
    'Frame Time',...
    'Minimum number of Tracks in Survival to Fit'};
dlgtitle = 'Parameters for the Survival Time distribution';
AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);
if ~isempty(AnalysisParam)
    AnalysisParam{6} = PB_method;

    % Send parameters and file names to the residence time GUI
    AnalyzeResTimes_App(1,PathName_PB,FileNames_PB,PathName_TF,FileNames_TF,AnalysisParam,get(gcf,'Position'));
end


% --------------------------------------------------------------------
function LoadFiltImageMenu_Callback(hObject, eventdata, handles)
% hObject    handle to LoadFiltImageMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

if isfield(handles.Process,'filterStack')
    replaceFilt = questdlg('Filtered Image Exists, Do you want to overwrite it?','Replace Filtered Image','Yes','No','No');
else
    replaceFilt = 'Yes';
end

if strcmp(replaceFilt,'Yes')
    title_str = 'Select the filtered image stack';
    if ~ispc; menu(title_str,'OK'); end
    [fname, pname] = uigetfile('*.tif','Select the filtered image stack');
    [handles.Process.filterStack, nImages] = TIFread(fullfile(pname,fname));

    if nImages ~= handles.Data.nImages
        warndlg('Warning, the number of images in the filtered stack does not match the number of images in the raw stack');
        return;
    end
    for i = 1:nImages
        handles.Process.filterStack(i).data = double(handles.Process.filterStack(i).data);
    end

    set(handles.StatusText,'String','Filtering Images... Done');
    drawnow;
    handles.Process.clims = [min(min(handles.Process.filterStack(1).data))...
        max(max(handles.Process.filterStack(1).data))];
    MaxBrightness = zeros(handles.Data.nImages,1);
    for i = 1:handles.Data.nImages
        MaxBrightness(i) = max(handles.Process.filterStack(i).data(:));
    end
    handles.Process.MaxBrightnessStack = 2*max(MaxBrightness); %give a 100% buffer above the maximum

    set(handles.imagePopup, 'Enable', 'on');


    if get(handles.imagePopup, 'Value') ==2
        handles.Current.Image = ...
            handles.Process.filterStack(handles.Current.Ix).data;
        handles.Current.clims = handles.Process.clims;
        set(handles.BlackValSlider,'Min',0,'Max',handles.Process.MaxBrightnessStack,'SliderStep',[1/(handles.Process.MaxBrightnessStack-1),10/(handles.Process.MaxBrightnessStack-1)]);
        set(handles.WhiteValSlider,'Min',0,'Max',handles.Process.MaxBrightnessStack,'SliderStep',[1/(handles.Process.MaxBrightnessStack-1),10/(handles.Process.MaxBrightnessStack-1)]);

        set(handles.BlackValEdit,'String',num2str(handles.Current.clims(1)));
        set(handles.BlackValSlider,'Value',handles.Current.clims(1));
        set(handles.WhiteValEdit,'String',num2str(handles.Current.clims(2)));
        set(handles.WhiteValSlider,'Value',handles.Current.clims(2));
        set(handles.axes1,'NextPlot','replacechildren');
        imagesc(handles.Current.Image,handles.Current.clims);
    end
    %Enable the find Peaks controls
    set(handles.findpeakButton,'Enable','on');
    set(handles.DetectThreshScan,'Enable','on');
    set(handles.fitPSF,'Enable','on');
    set(handles.thresholdEdit,'Enable','on');
    set(handles.windowEdit,'Enable','on');
    set(handles.SaveFilterMenu,'Enable','on');

end

% Update handles structure
guidata(hObject, handles);

% --------------------------------------------------------------------
function ROIsurvival_menu_Callback(hObject, eventdata, handles)
% hObject    handle to ROIsurvival_menu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

[surv, allLifetimes] = roiSurvival();

% --- Executes on selection change in TrackingMethodPopup.
function TrackingMethodPopup_Callback(hObject, eventdata, handles)
% hObject    handle to TrackingMethodPopup (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)



% --- Executes during object creation, after setting all properties.
function TrackingMethodPopup_CreateFcn(hObject, eventdata, handles)
% hObject    handle to TrackingMethodPopup (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --------------------------------------------------------------------
function SpotTrainMenu_Callback(hObject, eventdata, handles)
% hObject    handle to SpotTrainMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

Particles = handles.Tracking.Particles;
imStack = handles.Data.imageStack;
SpotTrainer(imStack,Particles);


% --- Executes on selection change in ParticlePopup.
function ParticlePopup_Callback(hObject, eventdata, handles)
% hObject    handle to ParticlePopup (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns ParticlePopup contents as cell array
%        contents{get(hObject,'Value')} returns selected item from ParticlePopup


% --- Executes during object creation, after setting all properties.
function ParticlePopup_CreateFcn(hObject, eventdata, handles)
% hObject    handle to ParticlePopup (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in filterPartButton.
function filterPartButton_Callback(hObject, eventdata, handles)
% hObject    handle to filterPartButton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%try to find the path the the trained models
matPath = path;
matTrack_str = strfind(matPath,'MatlabTrack_v');
sc = strfind(matPath,';');
ind1 = find(sc < matTrack_str(1),1,'last');
if isempty(ind1)
    ind1 = 0;
end
ind2 = find(sc > matTrack_str(1),1,'first');
if isempty(ind2)
    ind2 = length(matPath) + 1;
end

matTrack_D = matPath(sc(ind1)+1:sc(ind2)-1);
modelPath = [matTrack_D, filesep, 'Particle Training Sets'];

title_str = 'Select The Trained model file';
if ~ispc; menu(title_str,'OK'); end
[ai_part_fname, ai_part_pname] = uigetfile('*.mat','Select The Trained model file',modelPath);
set(handles.StatusText,'String','Filtering Particles...');
drawnow;
if ai_part_fname ~= 0
    IN = load(fullfile(ai_part_pname,ai_part_fname));
    B = IN.BagOtrees;
    Particles = handles.Tracking.Particles;

    pred = Particles(:,[4,7,8,9,12,14:18]);
    Yfit = predict(B,pred);
    resp = zeros(size(pred,1),1);
    for i = 1:length(resp)
        resp(i) = str2double(Yfit{i});
    end
    handles.Tracking.filtParticles = Particles(resp == 1,:);
    handles.arePeaksFiltered = 1;
    set(handles.ParticlePopup,'Enable','on');
    set(handles.ParticlePopup,'Value',2);

    set(handles.axes1,'NextPlot','replacechildren');
    imagesc(handles.Current.Image, handles.Current.clims);

    if get(handles.showParticles, 'Value')

        plotParticle(handles.Tracking.filtParticles, ...
            handles.Current.Ix, handles.isFitPSF);

    end

    if get(handles.showTracks, 'Value')
        plotTracks(handles.Current.Tracks, handles.Current.Ix);
    end

    if isfield(handles.Process,'ROIpos')
        if size(handles.Process.ROIpos,2) > 1
            ROI = handles.Process.ROIpos(:,handles.Current.Ix);
        else
            ROI = handles.Process.ROIpos(:,1);
        end
        plotROI(ROI);

    end
    impixelinfo;

end
set(handles.StatusText,'String','Filtering Particles...Done');
drawnow;
guidata(hObject,handles);




% --------------------------------------------------------------------
function SMEprjMenu_Callback(hObject, eventdata, handles)
% hObject    handle to SMEprjMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
title_str = 'Select Image from which to create an SME projection';
if ~ispc; menu(title_str,'OK'); end
[fname,pname] = uigetfile('*.tif','Select Image from which to create an SME projection');


if fname ~= 0
    set(handles.StatusText,'String','Generating SME projection...');
    drawnow
    I_out = SME_4D(fullfile(pname,fname));

    f_out = ['SME_',fname];
    imwrite(uint16(I_out(:,:,1,1)),fullfile(pname,f_out),'WriteMode','overwrite');
    for j = 2:size(I_out,4)
        imwrite(uint16(I_out(:,:,1,j)),fullfile(pname,f_out),'WriteMode','append');
    end
    for i = 2:size(I_out,3)
        for j = 1:size(I_out,4)
            imwrite(uint16(I_out(:,:,i,j)),fullfile(pname,f_out),'WriteMode','append');
        end
    end
end
set(handles.StatusText,'String','Generating SME projection...Done');
drawnow


% --- Executes on selection change in filterTypePopup.
function filterTypePopup_Callback(hObject, eventdata, handles)
% hObject    handle to filterTypePopup (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns filterTypePopup contents as cell array
%        contents{get(hObject,'Value')} returns selected item from filterTypePopup

val = get(hObject,'Value');

if val == 1
    set(handles.text5,'String','Lower limit');
    set(handles.text6,'String','Upper limit');
    set(handles.windowEdit,'String','7');
    set(handles.lpEdit,'Enable','on');
    set(handles.hpEdit,'Enable','on');
    set(handles.filterButton,'Enable','on');
    if ~isfield(handles.Process,'filterStack')
        set(handles.findpeakButton,'Enable','off');
        set(handles.DetectThreshScan,'Enable','off');
        set(handles.thresholdEdit,'Enable','off');
        set(handles.windowEdit,'Enable','off');
        set(handles.fitPSF,'Enable','off');
    else
        set(handles.findpeakButton,'Enable','on');
        set(handles.DetectThreshScan,'Enable','on');
        set(handles.thresholdEdit,'Enable','on');
        set(handles.windowEdit,'Enable','on');
        set(handles.fitPSF,'Enable','on');
    end

elseif val ==2
    set(handles.text6,'String','Width');
    set(handles.text5,'String','Sigma');
    set(handles.windowEdit,'String','3');
    set(handles.lpEdit,'Enable','on');
    set(handles.hpEdit,'Enable','on');
    set(handles.filterButton,'Enable','on');
    if ~isfield(handles.Process,'filterStack')
        set(handles.findpeakButton,'Enable','off');
        set(handles.DetectThreshScan,'Enable','off');
        set(handles.thresholdEdit,'Enable','off');
        set(handles.windowEdit,'Enable','off');
        set(handles.fitPSF,'Enable','off');
    else
        set(handles.findpeakButton,'Enable','on');
        set(handles.DetectThreshScan,'Enable','on');
        set(handles.thresholdEdit,'Enable','on');
        set(handles.windowEdit,'Enable','on');
        set(handles.fitPSF,'Enable','on');
    end
elseif val == 3
    set(handles.lpEdit,'Enable','off');
    set(handles.hpEdit,'Enable','off');
    set(handles.filterButton,'Enable','off');
    set(handles.thresholdEdit,'Enable','off');
    set(handles.fitPSF,'Enable','off','Value',0);
    set(handles.findpeakButton,'Enable','on');
    set(handles.DetectThreshScan,'Enable','on');

    set(handles.windowEdit,'String','7','Enable','on');


end

% --- Executes during object creation, after setting all properties.
function filterTypePopup_CreateFcn(hObject, eventdata, handles)
% hObject    handle to filterTypePopup (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --------------------------------------------------------------------
function TrackIntPlotMenu_Callback(hObject, eventdata, handles)
% hObject    handle to TrackIntPlotMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
if isfield(handles,'PreAnalysis')
    Tracks = handles.PreAnalysis.Tracks_um;
    FrameTime = handles.Parameters.Acquisition.frameTime;

    imStack = handles.Data.imageStack;
    tracks_px = handles.Tracking.Tracks;
    nTrks = max(Tracks(:,4));
    extTracks = [];
    tMax = max(Tracks(:,3));
    set(handles.StatusText,'String','Preparing Tracks for Intensity Plots...');
    drawnow;
    hwait = waitbar(0,'Preparing Tracks for Intensity Plots','Name','Track Intensity');

    for i = 1:nTrks
        %get the current track data (in px and um)
        curT = Tracks(Tracks(:,4) == i,:);
        curTpx = tracks_px(tracks_px(:,4) == i,:);

        %get the last position & frame
        lastFrame = curT(end,3);
        lastPos = curT(end,1:2);
        lastROI = curT(end,5);
        lastPosPx = curTpx(end,1:2);

        nFrames2add = tMax - lastFrame;

        %extend the track to the end of the time-course
        addTrk = zeros(nFrames2add,5);
        addTrk(:,1:2) = repmat(lastPosPx,nFrames2add,1);
        addTrk(:,3) = (lastFrame+1:tMax)';
        addTrk(:,4) = repmat(i,nFrames2add,1);
        addTrk(:,5) = repmat(lastROI,nFrames2add,1);
        if ~isempty(addTrk)
            addTrk = AddAiryIntensity(addTrk,handles.Parameters.Acquisition.pixelSize,imStack);
            addTrk(:,1:2) = repmat(lastPos,nFrames2add,1);
        else
            addTrk = [];
        end

        %concatenate to generate the new tracking data
        extTracks = [extTracks; curT; addTrk];
        waitbar(i/nTrks,hwait,'Preparing Tracks for Intensity Plots','Name','Track Intensity');
    end
    close(hwait);
    Tracks = extTracks;
    set(handles.StatusText,'String','Preparing Tracks for Intensity Plots...Done');
    drawnow;
    TrackPlotter(Tracks,FrameTime,get(gcf,'Position'));
    
else
    set(handles.StatusText,'String','Opening Track Intensity Plotting tool...Done');
    drawnow;
    TrackPlotter([],[],get(gcf,'Position'));
end


% --------------------------------------------------------------------
function Untitled_2_Callback(hObject, eventdata, handles)
% hObject    handle to Untitled_2 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)



% --------------------------------------------------------------------
function Untitled_4_Callback(hObject, eventdata, handles)
% hObject    handle to Untitled_4 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --------------------------------------------------------------------
function ResAnalOpenHist_Callback(hObject, eventdata, handles)
% hObject    handle to ResAnalOpenHist (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
AnalyzeResTimes_App();


% --- Executes when user attempts to close figure1.
function figure1_CloseRequestFcn(hObject, eventdata, handles)
% hObject    handle to figure1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: delete(hObject) closes the figure
%Check if parallel computing toolbox is available
VER = ver;

for i = 1:length(VER)
    parCompToolExist = strcmp('Parallel Computing Toolbox',VER(i).Name);
    if parCompToolExist
        break
    end
end

if parCompToolExist
    delete(gcp('nocreate'));
end
delete(hObject);


% --------------------------------------------------------------------
function PixelTcourse_Callback(hObject, eventdata, handles)
% hObject    handle to PixelTcourse (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

imStack = handles.Data.imageStack;
if handles.isFitPSF
    part = [handles.Tracking.Particles(:,10), handles.Tracking.Particles(:,11), handles.Tracking.Particles(:,6)];
else
    part = [handles.Tracking.Centroids(:,1:2), handles.Tracking.Centroids(:,6)];
end

prompt = {['Select the frame from which to take particle locations (1-', num2str(handles.Data.nImages), ')'] };

dlgtitle = 'Choose Frame';
definputs = {'1'};

frame = inputdlg(prompt,dlgtitle,1,definputs);

if str2double(frame) >= 1 && str2double(frame) <= handles.Data.nImages
    partFrame = part(part(:,3) == str2double(frame),1:2);
    partFrame = round(partFrame);
    for i = 1:length(partFrame)
        curPos = partFrame(i,:);
        IntTcourse(:,i) = measurePixelInt(imStack,curPos(2),curPos(1));
    end

    num2clip(IntTcourse);
    msgbox('Intensity time-courses copied to clipboard')


end



% --------------------------------------------------------------------
function MergeAnglesMenu_Callback(hObject, eventdata, handles)
% hObject    handle to MergeAnglesMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%select file to analyze
if isfield(handles, 'Data')
    title_str = 'Select tracking files or table to perform angle analysis';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select tracking files or table to perform angle analysis',...
        [handles.Data.pathName, handles.Data.fileName],'MultiSelect','on');
else
    title_str = 'Select tracking files or table to perform angle analysis';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select tracking files or table to perform angle analysis',...
        'MultiSelect','on');
end
if ~iscell(FileNames)
    fnames_tmp{1,1} = FileNames;
    FileNames = fnames_tmp;
    
end

if FileNames{1} == 0
    return;
end

defaults = {'10', num2str(handles.Parameters.Acquisition.frameTime), ...
    num2str(handles.Parameters.Analysis.Anisotropy_binT),...
    num2str(1e3*handles.Parameters.Analysis.Anisotropy_binD),...
    num2str(handles.Parameters.Analysis.Anisotropy_bootIter),...
    '1'};
prompt = {'Minimum track length (frames)',...
    'Frame interval (s)',...
    'Bin size for time (s)',...
    'Bin size for distance (nm)',...
    'Bootstrapping iterations',...
    'Remove Angles with small steps'};
dlgtitle = 'Parameters for the Angle Analysis';
AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);

if isempty(AnalysisParam)
    return
end

minTrkLength = str2double(AnalysisParam{1});
frameTime = str2double(AnalysisParam{2});
binWidth_t = str2double(AnalysisParam{3});
binWidth_d = 1e-3*str2double(AnalysisParam{4});
bootIter = str2double(AnalysisParam{5});
loc_prec_use = str2double(AnalysisParam{6});

%Update the Profile parameters


AngleAnalysis_App(FileNames, PathName,minTrkLength,frameTime,[],[binWidth_t,binWidth_d,bootIter,loc_prec_use],handles.useParallel,get(gcf,'Position'));

% 
% [angles,AC_t,AC_d] = calcAngles_Batch(minTrkLength, binWidth_t, binWidth_d, bootIter, 1);
% if ~isempty(angles)
%     [file_out,path_out] = uiputfile('*.mat','Select Save Location');
%     figure; t = tiledlayout(1,2);
% 
%     nexttile(t);
%     errorbar(1e3*AC_t(:,1),AC_t(:,2),AC_t(:,3),AC_t(:,4),'k');
%     ylabel('Anisotropy (log_2(0/180))');
%     xlabel('Time (ms)');
% 
%     nexttile(t);
%     errorbar(1e9*AC_d(:,1),AC_d(:,2),AC_d(:,3),AC_d(:,4),'k');
%     ylabel('Anisotropy (log_2(0/180))');
%     xlabel('Distance (nm)');
% 
%     if file_out ~= 0
%         save(fullfile(path_out,file_out),"angles","AC_t","AC_d");
%     end
% end


% --------------------------------------------------------------------
function trackFileMoveMenu_Callback(hObject, eventdata, handles)
% hObject    handle to trackFileMoveMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
output_flag = genSMTfoldstruct();


% --------------------------------------------------------------------
function TrackTableGenMenu_Callback(hObject, eventdata, handles)
% hObject    handle to TrackTableGenMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
trackingSaveDir = handles.Profiles(handles.curProfileID).trackingSaveDir;
lastCellProtein = handles.Profiles(handles.curProfileID).lastCellProtein;
def_dir = fullfile(trackingSaveDir,lastCellProtein);

title_str = 'Select directory where data are located';
if ~ispc; menu(title_str,'OK'); end
parentpath = uigetdir(def_dir,'Select directory where data are located');
if parentpath == 0
    return
end
pxSize_def = num2str(handles.Profiles(handles.curProfileID).pixelSize);
expTime_def = num2str(handles.Profiles(handles.curProfileID).exposureTime);
intervalTime_def = num2str(handles.Profiles(handles.curProfileID).frameTime);


prompt = {'Enter pixel size (um/pixel):', 'Enter exposure time (s):', 'Enter acquisition interval (s):'};
dlgtitle = 'Acquisition parameter input';
dims = [1 35];
definput = {pxSize_def, expTime_def, intervalTime_def};

acqParam  = inputdlg(prompt, dlgtitle, dims, definput);
if isempty(acqParam)
    return
else
    pixelSize_base   = str2double(acqParam{1});     % pixel size
    expTime  = str2double(acqParam{2});
    intervalTime = str2double(acqParam{3});
    genFullTrackTable(parentpath,pixelSize_base, expTime, intervalTime);
end


% --------------------------------------------------------------------
function pEManalysisMenu_Callback(hObject, eventdata, handles)
% hObject    handle to pEManalysisMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

pEM_fullAnalysis(handles.Parameters.Acquisition.pixelSize,handles.Parameters.Acquisition.frameTime,handles.useParallel);


% --------------------------------------------------------------------
function angles_pEM_Callback(hObject, eventdata, handles)
% hObject    handle to angles_pEM (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
defaults = {'0.01','50','0.05', '0.8','50'};
prompt = {'Bin width for time (s)',...
    'Bin width for motion (nm)',...
    'Min. Fraction of Population of state)',...
    'Min. State Probability',...
    'Number of Bootstrap Iterations'};
dlgtitle = 'Parameters for Angle Analysis';

AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);

if isempty(AnalysisParam)
    return
end


binWidth_T = str2double(AnalysisParam{1});
binWidth_D = 1e-3*str2double(AnalysisParam{2});
FracThresh = str2double(AnalysisParam{3});
ProbThresh = str2double(AnalysisParam{4});
BootIter = str2double(AnalysisParam{5});

title_str = 'Select pEM results file to analyze';
if ~ispc; menu(title_str,'OK'); end
[pEM_file,pEM_path] = uigetfile('*.mat','Select pEM results file to analyze','pEM results');
if pEM_file == 0
    return
end
IN = load(fullfile(pEM_path,pEM_file));

[angles, AC_t, AC_d] = calcAngles3_subpops(IN.pEMTable,FracThresh,ProbThresh,binWidth_D,binWidth_T,BootIter,handles.useParallel);

optSize = IN.pEMTable.optimalSize;

%determine if there is data for any of the states
nAngles = zeros(optSize,1);
for i = 1:optSize
    nAngles(i) = size(angles{i},1);
end
if max(nAngles) > 0
    [file_out,path_out] = uiputfile('*.mat','Select Save Location');
    figure; t = tiledlayout(1,2);

    nexttile(t);
    hold on;
    leg_ind = 1;
    for i = 1:optSize
        if ~isempty(angles{i})
            errorbar(1e3*AC_t{i}(:,1),AC_t{i}(:,2),AC_t{i}(:,3),AC_t{i}(:,4));
            Legend_str{leg_ind,:} = ['State ', num2str(i)];
            leg_ind = leg_ind + 1;

        end
    end
    ylabel('Anisotropy (log_2(0/180))');
    xlabel('Time (ms)');
    legend(Legend_str);

    nexttile(t);
    hold on;
    leg_ind = 1;
    for i = 1:optSize
        if ~isempty(angles{i})
            errorbar(1e3*AC_d{i}(:,1),AC_d{i}(:,2),AC_d{i}(:,3),AC_d{i}(:,4));
            Legend_str{leg_ind,:} = ['State ', num2str(i)];
            leg_ind = leg_ind + 1;
        end
    end
    ylabel('Anisotropy (log_2(0/180))');
    xlabel('Distance (nm)');
    legend(Legend_str);

    if file_out ~= 0
        save(fullfile(path_out,file_out),"angles","AC_t","AC_d");
    end
end


% --------------------------------------------------------------------
function peM_CeqCalcMenu_Callback(hObject, eventdata, handles)
% hObject    handle to peM_CeqCalcMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%
%Have the user specify the residence time analysis file
title_str = 'Select the residence time analysis file (Cancel to enter n_total)';
if ~ispc; menu(title_str,'OK'); end
[ResFile, ResPath] = uigetfile('*.mat','Select the residence time analysis file (Cancel to enter n_total)');
if ResFile == 0
    defaults = {'1'};
    prompt = {'Enter the Total number of particles tracked:'};
    dlgtitle = 'Total Molecules';

    N_tot_struct = inputdlg(prompt,dlgtitle, 1, defaults);
    if isempty(N_tot_struct)
        return
    end
    ResFile_fullpath = str2double(N_tot_struct{1});
else
    ResFile_fullpath = fullfile(ResPath,ResFile);
end


%Have the user specify the pEM analysis file
title_str = 'Select the pEM analysis file';
if ~ispc; menu(title_str,'OK'); end
[pEMfile, pEMpath] = uigetfile('*.mat','Select the pEM analysis file');

if pEMfile == 0
    return
end
pEMfile_fullpath = fullfile(pEMpath,pEMfile);

defaults = {'1'};
prompt = {'Enter the state number(s) that are diffusive (seperate multiple states with comma)'};
dlgtitle = 'Diffusive States';

AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);

if isempty(AnalysisParam)
    return
end

diffStateID = eval(['[', AnalysisParam{1},']']);

Ceq_prime = calcBoundFrac(diffStateID,ResFile_fullpath,pEMfile_fullpath,1);

num2clip(Ceq_prime);
msgbox('Bound Fraction copied to clipboard');


% --------------------------------------------------------------------
function ROIareas2clip_menu_Callback(hObject, eventdata, handles)
% hObject    handle to ROIareas2clip_menu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

ROIarea_px = handles.Process.ROIarea_px;

px_len = handles.Parameters.Acquisition.pixelSize;
px_area = px_len.^2;

ROIarea_um = px_area.*ROIarea_px;
num2clip(ROIarea_um);
msgbox('ROI areas copied to clipboard');


% --------------------------------------------------------------------
function SetAutoROIparams_Callback(hObject, eventdata, handles)
% hObject    handle to SetAutoROIparams (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
QT_location = getQuantiTrackLoc();
paramTab = 7; %Opens with Auto ROI tab
profileEditor_gui = QuantiTrack_SetParams_App(handles.figure1, handles.Profiles,...
    handles.curProfileID,QT_location, paramTab, get(gcf,'Position'));

waitfor(profileEditor_gui);

%Retrieve the preprocessing results
OUTvars = getappdata(handles.figure1,'QuantiTrackParamEditorVals');
handles.Profiles = OUTvars{1};
handles.curProfileID = OUTvars{2};

handles = setParamValues(handles);


% Update handles structure
guidata(hObject, handles);


% --------------------------------------------------------------------
function Untitled_5_Callback(hObject, eventdata, handles)
% hObject    handle to Untitled_5 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --------------------------------------------------------------------
function autoROIsLarge_Callback(hObject, eventdata, handles)
% hObject    handle to autoROIsLarge (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%Check if ROI data already exists
if isfield(handles.Process,'ROIpos')
    dlgout = questdlg('Existing ROI data will be overwritten, Continue?','Automatic ROIs','OK','Cancel','Cancel');
    if strcmp(dlgout,'Cancel')
        return
    end
end

%Check if the path is set
if isfield(handles.Data,'pathName') && ~isempty(handles.Data.pathName)
    defPath = handles.Data.pathName;
else
    defPath = pwd;
end


%Allow user to choose the reference image
title_str = 'Open Reference Image';
if ~ispc; menu(title_str,'OK'); end
[RefFile, RefPath] = uigetfile('*.tif','Open Reference Image',defPath);
if RefFile ~= 0
    set(handles.StatusText,'String','Reading Reference Image...');
    drawnow;
    fwait = waitbar(0,'Reading Reference Image','Name','Findng ROIs');
    [RefIm, nImRef] = TIFread(fullfile(RefPath,RefFile));
    set(handles.StatusText,'String','Locating ROIs...');
    drawnow;
    R = handles.Parameters.autoROI.ROIradius;
    currDisk = handles.Parameters.autoROI.morphRadius;
    WindowSz = handles.Parameters.autoROI.filtWindow ;
    Thresh = handles.Parameters.autoROI.indTH;
    th1 = handles.Parameters.autoROI.sumTH;
    RefStack_3d = zeros(size(RefIm(1).data,1),size(RefIm(1).data,2),nImRef);
    for i = 1:nImRef
        RefStack_3d(:,:,i) = double(RefIm(i).data);
        
    end
    handles.Process.RefImage = sum(RefStack_3d,3);
    
    


    [ROIpos, ROIimage,th1_used] =autoROIs3(RefIm,nImRef,R,WindowSz,currDisk,th1,fwait);
    if isempty(ROIpos)
        warndlg('No ROIs detected, so nothing has been added to the ROI list','No ROIs');
    else
        %Adjust the threshold parameter if desired
        if th1 == 0  && max(th1_used) ~= th1
            Th_save = questdlg('Do you want to save the threshold used for this image?','Threshold','Yes','No','Yes');
            if strcmp(Th_save,'Yes')
                handles.Parameters.autoROI.sumTH = max(th1_used);
                handles = setParamValues(handles);
            end
        end
        UseClasses = questdlg('Do you want to classify ROIs?','Classify ROIs','Yes','No','No');
        if strcmp(UseClasses,'Yes')
            prompt = {'Enter Class name'};
            title = 'ROI Classification';
            def = {'Class1'};

            NewClass1 = inputdlg(prompt,title,1,def);
            ROIClass = cell(size(ROIpos,1),1);
            AllROIClasses{1,:} = NewClass1(1,:);
            for i = 1:size(ROIpos,1)
                ROIClass{i,:} = NewClass1(1,:);
            end
        end
        waitbar(0.8,fwait,'Calculating Mask');
        outsideROIset = questdlg('Do you want to track outside of the detected ROIs?','Add external ROI','Yes','No','Yes');
        %Add additional ROI for areas outside detected ROIs

        if strcmp(outsideROIset,'Yes')
            ROIimage{end+1,:} = ones(size(ROIimage{1,:}));
            [fr,fc] = find(ROIimage{end,:} == 1, 1, 'first');
            B = bwtraceboundary(ROIimage{end,:},[fr,fc],'n');
            ROIpos{end+1,:} = [B(:,2),B(:,1)];
            if strcmp(UseClasses,'Yes')
                prompt = {'Enter Class name'};
                title = 'ROI Classification';
                def = {'Class2'};

                NewClass2 = inputdlg(prompt,title,1,def);
                ROIClass{end+1,:} = NewClass2(1,:);
                AllROIClasses{2,:} = NewClass2(1,:);
            end
        end
        waitbar(0.9,fwait,'Calculating Mask');
        handles.Process.ROIpos = ROIpos;
        handles.Process.ROIimage = ROIimage;
        handles.Process.autoROIparamUsed = [Thresh,th1_used];
        handles.Process.ROIlabel = cell(size(ROIpos,1),1);
        for i = 1:size(ROIpos,1)
            d = num2str(i);

            handles.Process.ROIlabel{i,:} = ['ROI', d];
        end
        set(handles.ROIList,'String',handles.Process.ROIlabel);
        set(handles.ROIList,'Value',1);
        if size(handles.Process.ROIpos,2) > 1
            ROI = handles.Process.ROIpos(:,handles.Current.Ix);
        else
            ROI = handles.Process.ROIpos(:,1);
        end
        if strcmp(UseClasses,'Yes')
            handles.Process.ROIClass = ROIClass;
            handles.Process.AllROIClasses = AllROIClasses;
            set(handles.ROIClassCur_text,'String',handles.Process.ROIClass{1,:});
        else
            set(handles.ROIClassCur_text,'String','Not Defined');
        end
        plotROI(ROI, handles.axes1);
        set(handles.StatusText,'String','Locating ROIs...Done');
        set(handles.CopyROI,'Enable','on');
        set(handles.roiRemovePush,'Enable','on');
        set(handles.roiNamePush,'Enable','on');
        set(handles.ROIareas2clip_menu,'Enable','on');
        set(handles.ChangeROIClass,'Enable','on');

        for i = 1:size(ROIimage,1)
            for j = 1:size(ROIimage,2)
                handles.Process.ROIarea_px(i,j) = sum(sum(ROIimage{i,j}));
            end
        end
    end

    if isfield(handles.Process,'filterStack')
        set(handles.findpeakButton,'Enable','on');
        set(handles.DetectThreshScan,'Enable','on');
    end
    drawnow;
    waitbar(1,fwait,'Calculating Mask');

    close(fwait);
    RefDesc = 'Sum of Other';
    set(handles.RefImageDescription,'String',RefDesc);
    set(handles.RemRefImage,'Enable','on');
end


guidata(hObject,handles);


% --------------------------------------------------------------------
function mergeTrackAreas_Callback(hObject, eventdata, handles)
% hObject    handle to mergeTrackAreas (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%Ask what the minimum track length should be

prompt = {'Specify the minimum track length in frames'};
title = 'Minimum track length';
def = {'100'};

NewPars = inputdlg(prompt,title,1,def);

if isempty(NewPars)
    return
end

minTrkLen = str2double(NewPars);

[~, ~, ~, ~, Area, ~, nPts] = calcConfinementD_Batch(minTrkLen);
Area = Area.*1e-3.*1e-3;
figure; histogram(Area);
xlabel('Area (\mum^2)');
ylabel('Counts');
num2clip([Area,nPts]);
msgbox('Track areas copied to clipboard');


% --- Executes on button press in LoadFromOMEROpush.
function LoadFromOMEROpush_Callback(hObject, eventdata, handles)
% hObject    handle to LoadFromOMEROpush (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%update the status string
set(handles.StatusText,'String','Loading in OMERO dependencies...' )
drawnow;
loadOmero();

%update the status string
set(handles.StatusText,'String','Select Movie from OMERO server...' )
drawnow;
%Determine if we've connected to an OMERO server already in this session

if isempty(getappdata(0,'OMEROuser'))
    happ = LoadSingleMovieOMERO();
else

    username = getappdata(0,'OMEROuser');
    password = getappdata(0,'OMEROpwd');
    serverIP = getappdata(0,'OMEROserverIP');
    serverPort = getappdata(0,'OMEROserverPort');
    happ = LoadSingleMovieOMERO(username,password,serverIP,serverPort);
end
waitfor(happ);

imageStack = getappdata(0,'OMEROimStack');
if isempty(imageStack)
    set(handles.StatusText,'String','Loading from OMERO server...Aborted' )
    drawnow;
    return
else
    set(handles.StatusText,'String','Reading Image...');
    drawnow;
    nImages = length(imageStack);
    % Reset Data fields;
    handles.Data = [];

    % Update Handles
    handles.Data.fileName = convertStringsToChars(getappdata(0,'OMEROimName'));
    handles.Data.pathName = 'OMERO';
    tic
    [imageStack, nImages] = TIFread([pwd,filesep,'OMERO_temp_save',filesep,handles.Data.fileName]);

    set(handles.StatusText,'String','Reading Image...Done');
    drawnow;
    rmdir([pwd,filesep,'OMERO_temp_save'],'s');

    % Reset Data fields;
    handles.Data = [];

    % Update Handles
    handles.Data.fileName = convertStringsToChars(getappdata(0,'OMEROimName'));
    handles.Data.pathName = 'OMERO';

    handles.Data.imageStack = imageStack;
    handles.Data.nImages = nImages;

    % Reset all the fields (opening a new file you will lose the unsaved
    % changes to the current file).

    handles.Process = [];
    handles.Process.ROIClass = [];
    handles.Parameters.Used = [];
    handles.Tracking = [];
    handles.Analysis = [];
    handles.PreAnalysis = [];
    handles.Current = [];
    handles.Current.Ix = 1;
    % Select current image and set colormap limits.
    handles.Current.Image = handles.Data.imageStack(handles.Current.Ix).data;
    handles.Data.clims = [min(min(handles.Current.Image))...
        max(max(handles.Current.Image))];
    handles.Current.clims = handles.Data.clims;
    MaxBrightness = zeros(handles.Data.nImages,1);
    for i = 1:handles.Data.nImages
        MaxBrightness(i) = max(handles.Data.imageStack(i).data(:));
    end
    handles.Data.MaxBrightnessStack = 2*max(MaxBrightness); %give a 100% buffer above the maximum
    set(handles.BlackValSlider,'Min',0,'Max',handles.Data.MaxBrightnessStack,'SliderStep',[1/(handles.Data.MaxBrightnessStack-1),10/(handles.Data.MaxBrightnessStack-1)]);
    set(handles.WhiteValSlider,'Min',0,'Max',handles.Data.MaxBrightnessStack,'SliderStep',[1/(handles.Data.MaxBrightnessStack-1),10/(handles.Data.MaxBrightnessStack-1)]);

    set(handles.BlackValEdit,'String',num2str(handles.Current.clims(1)));
    set(handles.BlackValSlider,'Value',handles.Current.clims(1));
    set(handles.WhiteValEdit,'String',num2str(handles.Current.clims(2)));
    set(handles.WhiteValSlider,'Value',handles.Current.clims(2));

    %Reset the ROI list
    set(handles.ROIList,'Value',1);
    set(handles.ROIList,'String','');


    % Enable the image slider
    if handles.Data.nImages > 1
        % Set Minimum of image slider
        set(handles.imageSlider,'Min', handles.Current.Ix);
        % Set Maximum of image slider
        set(handles.imageSlider,'Max', handles.Data.nImages);
        % Set Value of image slider
        set(handles.imageSlider,'Value', handles.Current.Ix);
        % Set Step of image slider
        set(handles.imageSlider, 'SliderStep', [1/(handles.Data.nImages-1)...
            1/(handles.Data.nImages-1)]);
        % Set Image counter
        set(handles.imageCounter, 'String', ['Image ', ...
            num2str(handles.Current.Ix),'/',num2str(handles.Data.nImages)]);
    end

    % Disable the options to visualize filtered images
    set(handles.imagePopup, 'Value',1);
    set(handles.imagePopup, 'Enable', 'off');

    % Disable the otpions to visualize hand checked tracks
    set(handles.TrackPopUp, 'Value',1);
    set(handles.TrackPopUp, 'Enable', 'off');

    % Disable the options to visualize localized particles
    set(handles.showParticles, 'Value', 0);
    set(handles.showParticles, 'Enable', 'off');
    set(handles.filterPartButton,'Enable','off');


    % Disable the options to visualize the tracks
    set(handles.showTracks, 'Value', 0);
    set(handles.showTracks, 'Enable', 'off');

    %Enable the roi button
    set(handles.roiButton,'Enable','on');
    set(handles.LoadROIfromFile,'Enable','on');
    set(handles.StandardROIbutton,'Enable','on');
    set(handles.RemRefImage,'Enable','off');

    %Diable the ROI delete & ROI rename buttons
    set(handles.roiRemovePush,'Enable','off');
    set(handles.roiNamePush,'Enable','off');
    set(handles.ChangeROIClass,'Enable','off');

    %Reset the Classification display
    set(handles.ROIClassCur_text,'String','');


    %Enable the filter button
    set(handles.filterButton,'Enable','on');
    set(handles.filterTypePopup,'Enable','on');
    set(handles.lpEdit,'Enable','on');
    set(handles.hpEdit,'Enable','on');


    % Display current Image

    colormap(gray);
    set(handles.axes1,'NextPlot','replace');
    imagesc(handles.Current.Image, handles.Current.clims);
    axis image;
    impixelinfo;
    set(handles.ImportMMorphROIs,'Enable','on');
    set(handles.ImportImageJROIs,'Enable','on');

    set(handles.TrackingMethodPopup,'Enable','off');
    set(handles.TrackingMethodPopup,'Value',1);
    set(handles.PixelTcourse,'Enable','off');

    set(handles.ROIareaField,'String','');
    set(handles.ROIareas2clip_menu,'Enable','off');
    set(handles.autoROImenu,'Enable','on');
    set(handles.autoROIsLarge,'Enable','on');
end
% Update handles structure
guidata(hObject, handles);



% --------------------------------------------------------------------
function CheckTrackMenu_Callback(hObject, eventdata, handles)
% hObject    handle to CheckTrackMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

handles.PreAnalysis = [];
handles.Analysis = [];
handles.Parameters.Used.discardCheck = handles.Parameters.discardCheck;

if ~isfield(handles.Tracking, 'Tracks')
    errordlg('You need to track the particles first!');
    return
end



if isfield(handles.Tracking, 'CheckTracks')

    button = questdlg(['Some tracks have already been edited. ';...
        'Do you want to continue or start over?'],'Edited Tracks Found', ...
        'Continue', 'Start Over','Continue');

else
    button = 'Start Over';

end

switch button

    case 'Start Over'
        TracksTemp = discardTracks(handles.Tracking.Tracks, ...
            handles.Parameters.discardCheck);
        if ~isfield(handles,'Process')
            handles.Process.ROIpos = [];
        else
            if ~isfield(handles.Process,'ROIpos')
                handles.Process.ROIpos = [];
            end
        end

        AnalysisType = 'Points';
        if handles.isFitPSF
            if strcmp(AnalysisType,'Points')
                hCheckGUI = checkTracks2_GUI...
                    (handles.Data.imageStack, TracksTemp, handles.Tracking.Particles, handles.Process);

                waitfor(hCheckGUI);
                handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                handles.Tracking.TrackDim = [];
            else
                handles.Tracking.TrackDim = zeros(max(TracksTemp(:,4)),9);
                [handles.Tracking.CheckTracks, handles.Tracking.CheckParticles,handles.Tracking.TrackDim] = checkTracks3_GUI...
                    (handles.Data.imageStack, TracksTemp, handles.Tracking.Particles, handles.Process,handles.Tracking.TrackDim);
                handles.Tracking.TrackDim(handles.Tracking.TrackDim(:,1) == 0,:) = [];
            end
        else
            if strcmp(AnalysisType,'Points')
                hCheckGUI = checkTracks2_GUI...
                    (handles.Data.imageStack, TracksTemp, handles.Tracking.Centroids, handles.Process);
                %                 [handles.Tracking.CheckTracks handles.Tracking.CheckParticles] = checkTracks2_GUI...
                %                     (handles.Data.imageStack, TracksTemp, handles.Tracking.Centroids, handles.Process);
                waitfor(hCheckGUI);
                handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                handles.Tracking.TrackDim = [];
            else
                handles.Tracking.TrackDim = zeros(max(TracksTemp(:,4)),9);
                [handles.Tracking.CheckTracks, handles.Tracking.CheckParticles,handles.Tracking.TrackDim] = checkTracks3_GUI...
                    (handles.Data.imageStack, TracksTemp, handles.Tracking.Centroids, handles.Process,handles.Tracking.TrackDim);
                handles.Tracking.TrackDim(handles.Tracking.TrackDim(:,1) == 0,:) = [];
            end
        end

    case 'Continue'

        AnalysisType = 'Points';

        if isfield(handles.Tracking, 'CheckParticles')
            if strcmp(AnalysisType,'Points')
                hCheckGUI = checkTracks2_GUI...
                    (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.CheckParticles, handles.Process);

                waitfor(hCheckGUI);
                handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                handles.Tracking.TrackDim = [];
            else
                [handles.Tracking.CheckTracks handles.Tracking.CheckParticles,handles.Tracking.TrackDim] = checkTracks3_GUI...
                    (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.CheckParticles, handles.Process,handles.Tracking.TrackDim);
                handles.Tracking.TrackDim(handles.Tracking.TrackDim(:,1) == 0,:) = [];
            end
        else

            if handles.isFitPSF
                if strcmp(AnalysisType,'Points')
                    hCheckGUI = checkTracks2_GUI...
                        (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.Particles, handles.Process);

                    waitfor(hCheckGUI);
                    handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                    handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                    handles.Tracking.TrackDim = [];
                else
                    [handles.Tracking.CheckTracks handles.Tracking.CheckParticles,handles.Tracking.TrackDim] = checkTracks3_GUI...
                        (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.Particles, handles.Process,handles.Tracking.TrackDim);
                    handles.Tracking.TrackDim(handles.Tracking.TrackDim(:,1) == 0,:) = [];

                end
            else
                if strcmp(AnalysisType,'Points')
                    hCheckGUI = checkTracks2_GUI...
                        (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.Centroids, handles.Process);

                    waitfor(hCheckGUI);
                    handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                    handles.Tracking.CheckParticles = getappdata(0,'outParticles');

                    handles.Tracking.TrackDim = [];
                else
                    [handles.Tracking.CheckTracks handles.Tracking.CheckParticles,handles.Tracking.TrackDim] = checkTracks3_GUI...
                        (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.Centroids, handles.Process,handles.Tracking.TrackDim);
                    handles.Tracking.TrackDim(handles.Tracking.TrackDim(:,1) == 0,:) = [];
                end
            end
        end
end



% Enable the otpions to visualize hand checked tracks
set(handles.TrackPopUp, 'Value', 2);
set(handles.TrackPopUp, 'Enable', 'on');
handles.Current.Tracks = handles.Tracking.CheckTracks;
plotTracks(handles.Current.Tracks,handles.Current.Ix);


% Update handles structure
guidata(hObject, handles);


% --------------------------------------------------------------------
function TrackDim_menu_Callback(hObject, eventdata, handles)
% hObject    handle to TrackDim_menu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

handles.PreAnalysis = [];
handles.Analysis = [];
handles.Parameters.Used.discardCheck = handles.Parameters.discardCheck;

if ~isfield(handles.Tracking, 'Tracks')
    errordlg('You need to track the particles first!');
    return
end

if isfield(handles.Tracking, 'CheckTracks')

    button = questdlg(['Some tracks have already been edited. ';...
        'Do you want to continue or start over?'],'Edited Tracks Found', ...
        'Continue', 'Start Over','Continue');

else
    button = 'Start Over';

end

switch button

    case 'Start Over'
        TracksTemp = discardTracks(handles.Tracking.Tracks, ...
            handles.Parameters.discardCheck);
        if ~isfield(handles,'Process')
            handles.Process.ROIpos = [];
        else
            if ~isfield(handles.Process,'ROIpos')
                handles.Process.ROIpos = [];
            end
        end

        AnalysisType = 'Dimensions';
        if handles.isFitPSF
            if strcmp(AnalysisType,'Points')
                hCheckGUI = checkTracks2_GUI...
                    (handles.Data.imageStack, TracksTemp, handles.Tracking.Particles, handles.Process);

                waitfor(hCheckGUI);
                handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                handles.Tracking.TrackDim = [];
            else
                handles.Tracking.TrackDim = zeros(max(TracksTemp(:,4)),9);
                hCheckGUI = checkTracks3_GUI...
                    (handles.Data.imageStack, TracksTemp, handles.Tracking.Particles, handles.Process,handles.Tracking.TrackDim);

                waitfor(hCheckGUI);
                handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                handles.Tracking.TrackDim = getappdata(0,'outTrackDim');
                handles.Tracking.TrackDim(handles.Tracking.TrackDim(:,1) == 0,:) = [];
            end
        else
            if strcmp(AnalysisType,'Points')
                hCheckGUI = checkTracks2_GUI...
                    (handles.Data.imageStack, TracksTemp, handles.Tracking.Centroids, handles.Process);

                waitfor(hCheckGUI);
                handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                handles.Tracking.TrackDim = [];
            else
                handles.Tracking.TrackDim = zeros(max(TracksTemp(:,4)),9);
                hCheckGUI = checkTracks3_GUI...
                    (handles.Data.imageStack, TracksTemp, handles.Tracking.Centroids, handles.Process,handles.Tracking.TrackDim);

                waitfor(hCheckGUI);
                handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                handles.Tracking.TrackDim = getappdata(0,'outTrackDim');
                handles.Tracking.TrackDim(handles.Tracking.TrackDim(:,1) == 0,:) = [];
            end
        end

    case 'Continue'
        AnalysisType = 'Dimensions';
        if isfield(handles.Tracking, 'CheckParticles')
            if strcmp(AnalysisType,'Points')
                hCheckGUI = checkTracks2_GUI...
                    (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.CheckParticles, handles.Process);

                waitfor(hCheckGUI);
                handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                handles.Tracking.TrackDim = [];
            else
                hCheckGUI = checkTracks3_GUI...
                    (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.CheckParticles, handles.Process,handles.Tracking.TrackDim);

                waitfor(hCheckGUI);
                handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                handles.Tracking.TrackDim = getappdata(0,'outTrackDim');
                handles.Tracking.TrackDim(handles.Tracking.TrackDim(:,1) == 0,:) = [];
            end
        else

            if handles.isFitPSF
                if strcmp(AnalysisType,'Points')
                    hCheckGUI = checkTracks2_GUI...
                        (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.Particles, handles.Process);

                    waitfor(hCheckGUI);
                    handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                    handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                    handles.Tracking.TrackDim = [];
                else
                    hCheckGUI = checkTracks3_GUI...
                        (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.Particles, handles.Process,handles.Tracking.TrackDim);

                    waitfor(hCheckGUI);
                    handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                    handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                    handles.Tracking.TrackDim = getappdata(0,'outTrackDim');
                    handles.Tracking.TrackDim(handles.Tracking.TrackDim(:,1) == 0,:) = [];

                end
            else
                if strcmp(AnalysisType,'Points')
                    hCheckGUI = checkTracks2_GUI...
                        (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.Centroids, handles.Process);

                    waitfor(hCheckGUI);
                    handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                    handles.Tracking.CheckParticles = getappdata(0,'outParticles');

                    handles.Tracking.TrackDim = [];
                else
                    hCheckGUI = checkTracks3_GUI...
                        (handles.Data.imageStack, handles.Tracking.CheckTracks, handles.Tracking.Centroids, handles.Process,handles.Tracking.TrackDim);

                    waitfor(hCheckGUI);
                    handles.Tracking.CheckTracks = getappdata(0,'outTracks');
                    handles.Tracking.CheckParticles = getappdata(0,'outParticles');
                    handles.Tracking.TrackDim = getappdata(0,'outTrackDim');
                    handles.Tracking.TrackDim(handles.Tracking.TrackDim(:,1) == 0,:) = [];
                end
            end
        end
end



% Enable the otpions to visualize hand checked tracks
set(handles.TrackPopUp, 'Value', 2);
set(handles.TrackPopUp, 'Enable', 'on');
handles.Current.Tracks = handles.Tracking.CheckTracks;
plotTracks(handles.Current.Tracks,handles.Current.Ix);


% Update handles structure
guidata(hObject, handles);



function pixelSizeNM_edit_Callback(hObject, eventdata, handles)
% hObject    handle to pixelSizeNM_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of pixelSizeNM_edit as text
%        str2double(get(hObject,'String')) returns contents of pixelSizeNM_edit as a double

handles.Parameters.Acquisition.pixelSize = str2double(get(hObject,'String'))/1000;

if handles.Parameters.Acquisition.pixelSize ~= handles.Parameters.DefAcquisition.pixelSize
    set(handles.UpdateDefaultButton,'Enable','on');
end

% Update handles structure
guidata(hObject, handles);


% --- Executes during object creation, after setting all properties.
function pixelSizeNM_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to pixelSizeNM_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function frameTime_edit_Callback(hObject, eventdata, handles)
% hObject    handle to frameTime_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of frameTime_edit as text
%        str2double(get(hObject,'String')) returns contents of frameTime_edit as a double

handles.Parameters.Acquisition.frameTime = str2double(get(hObject,'String'));
if handles.Parameters.Acquisition.frameTime ~= handles.Parameters.DefAcquisition.frameTime
    set(handles.UpdateDefaultButton,'Enable','on');
end
% Update handles structure
guidata(hObject, handles);

% --- Executes during object creation, after setting all properties.
function frameTime_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to frameTime_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in UpdateDefaultButton.
function UpdateDefaultButton_Callback(hObject, eventdata, handles)
% hObject    handle to UpdateDefaultButton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

qstring = {'Do you want to overwrite';...
    'the current Profile acquisition parameters?'};
Qst = questdlg(qstring,'Overwrite?');

if strcmp(Qst, 'Yes')
    handles.Profiles(handles.curProfileID).pixelSize = handles.Parameters.Acquisition.pixelSize;
    handles.Profiles(handles.curProfileID).frameTime = handles.Parameters.Acquisition.frameTime;
    handles.Profiles(handles.curProfileID).objNA = handles.Parameters.Acquisition.NA;
    handles.Profiles(handles.curProfileID).lambda = handles.Parameters.Acquisition.EmWavelength;
    Profiles = handles.Profiles;
    lastProfile = handles.curProfileID;
    QT_location = getQuantiTrackLoc();
    save(fullfile(QT_location,'QuantiTrack_localDefaults.mat'), 'Profiles','lastProfile');
    set(hObject,'Enable','off')
    handles.Parameters.DefAcquisition.pixelSize = handles.Parameters.Acquisition.pixelSize;
    handles.Parameters.DefAcquisition.frameTime = handles.Parameters.Acquisition.frameTime;
    handles.Parameters.DefAcquisition.NA = handles.Parameters.Acquisition.NA;
    handles.Parameters.DefAcquisition.EmWavelength = handles.Parameters.Acquisition.EmWavelength;

end
% Update handles structure
guidata(hObject, handles);



function NAedit_Callback(hObject, eventdata, handles)
% hObject    handle to NAedit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of NAedit as text
%        str2double(get(hObject,'String')) returns contents of NAedit as a double
handles.Parameters.Acquisition.NA = str2double(get(hObject,'String'));

if handles.Parameters.Acquisition.NA ~= handles.Parameters.DefAcquisition.NA
    set(handles.UpdateDefaultButton,'Enable','on');
end

% Update handles structure
guidata(hObject, handles);

% --- Executes during object creation, after setting all properties.
function NAedit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to NAedit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function lambda_nm_edit_Callback(hObject, eventdata, handles)
% hObject    handle to lambda_nm_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of lambda_nm_edit as text
%        str2double(get(hObject,'String')) returns contents of lambda_nm_edit as a double
handles.Parameters.Acquisition.EmWavelength = str2double(get(hObject,'String'))./1000;
if handles.Parameters.Acquisition.EmWavelength ~= handles.Parameters.DefAcquisition.EmWavelength
    set(handles.UpdateDefaultButton,'Enable','on');
end

% Update handles structure
guidata(hObject, handles);

% --- Executes during object creation, after setting all properties.
function lambda_nm_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to lambda_nm_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --------------------------------------------------------------------
function ExportParamsMenu_Callback(hObject, eventdata, handles)
% hObject    handle to ExportParamsMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% Create a Vector with the analysis Params and export it to clipboard

% Copy Tracking Parameters
if ~isfield (handles.Parameters.Used, 'Tracking')
    errordlg('You need to track your data first!');
    return
end
Params = handles.Parameters.Used.Tracking;

if isfield (handles,'isFitPSF')
    Params(8) = handles.isFitPSF;
end

% Copy Check parameters
if isfield (handles.Parameters.Used, 'discardCheck')
    Params(9) = handles.Parameters.Used.discardCheck;
end

% Copy Acquisition parameters
if isfield (handles.Parameters.Used,'Acquisition')
    Params(10:13) = [handles.Parameters.Used.Acquisition.pixelSize,...
        handles.Parameters.Used.Acquisition.frameTime, ...
        handles.Parameters.Used.Acquisition.NA, ...
        handles.Parameters.Used.Acquisition.EmWavelength];
end

% Copy Analysis Parameters
if isfield (handles.Parameters.Used,'Analysis')
    Params(14:16) = [handles.Parameters.Used.Analysis.JHistBinSize,...
        handles.Parameters.Used.Analysis.JHistMaxFrameN,...
        handles.Parameters.Used.Analysis.MSD_fit_Threshold];
end

% Copy Analysis Parameters
if isfield (handles.Parameters.Used,'Bound')
    Params(17:19) = [handles.Parameters.Used.Bound.ThreshL...
        handles.Parameters.Used.Bound.ThreshH,...
        handles.Parameters.Used.Bound.minBoundFrames];
end

num2clip(Params);
msgbox('The parameters have been copied to the clipboard');

% --------------------------------------------------------------------
function Untitled_7_Callback(hObject, eventdata, handles)
% hObject    handle to Untitled_5 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --- Executes on button press in AngleAnalysisButton.
function AngleAnalysisButton_Callback(hObject, eventdata, handles)
% hObject    handle to AngleAnalysisButton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
defaults = {'10', num2str(handles.Parameters.Acquisition.frameTime), ...
    num2str(handles.Parameters.Analysis.Anisotropy_binT),...
    num2str(handles.Parameters.Analysis.Anisotropy_binD),...
    '1'};
prompt = {'Minimum track length (frames)',...
    'Frame interval (s)',...
    'Bin size for time (s)',...
    'Bin size for distance (nm)',...
    'Remove Angles with small steps'};
dlgtitle = 'Parameters for the Angle Analysis';
AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);

if isempty(AnalysisParam)
    return
end
minTrkLength = str2double(AnalysisParam{1});
frameTime = str2double(AnalysisParam{2});
binWidth_t = str2double(AnalysisParam{3});
binWidth_d = 1e-3*str2double(AnalysisParam{4});

Tracks = handles.PreAnalysis.Tracks_um;
frameTime = handles.Parameters.Acquisition.frameTime;
fileName = fullfile(handles.Data.pathName,handles.Data.fileName);
if str2double(AnalysisParam{5}) == 1
    pxSize = handles.Parameters.Acquisition.pixelSize;
    
    loc_prec = handles.Tracking.LocPrecision_px.*pxSize;
else
    loc_prec = 0;
end
AngleAnalysis_App(Tracks,[],2,frameTime,fileName,[binWidth_t,binWidth_d,loc_prec],handles.useParallel,get(gcf,'Position'));


% --------------------------------------------------------------------
function MSD_merge_Callback(hObject, eventdata, handles)
% hObject    handle to MSD_merge (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

if isfield(handles, 'Data')
    title_str = 'Select tracking files or table to compute MSD curve';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select tracking files or table to compute MSD curve',...
        [handles.Data.pathName, handles.Data.fileName],'MultiSelect','on');
else
    title_str = 'Select tracking files or table to compute MSD curve';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select tracking files or table to compute MSD curve',...
        'MultiSelect','on');
end
if ~iscell(FileNames)
    fnames_tmp{1,1} = FileNames;
    FileNames = fnames_tmp;
    
end
if FileNames{1} == 0
    return;
end

defaults = {'10', num2str(handles.Parameters.Acquisition.frameTime)};
prompt = {'Minimum length of tracks',...
    'frame interval (s)'};
dlgtitle = 'Parameters for the Survival Time distribution';
AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);

if isempty(AnalysisParam)
    return
end

minTrkLength = str2double(AnalysisParam{1});
frameTime = str2double(AnalysisParam{2});

MSD_Analysis_App(FileNames,PathName,minTrkLength,frameTime,[], get(gcf,'Position'))
    



% --------------------------------------------------------------------
function makeMoviesBatch_Callback(hObject, eventdata, handles)
% hObject    handle to makeMoviesBatch (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --------------------------------------------------------------------
function makeMoviesTrackFiles_Callback(hObject, eventdata, handles)
% hObject    handle to makeMoviesTrackFiles (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --------------------------------------------------------------------
function MovieFromTracking_Callback(hObject, eventdata, handles)
% hObject    handle to MovieFromTracking (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
if isfield(handles, 'Data')
    title_str = 'Select Tracking Files to make Movies';
    if ~ispc; menu(title_str,'OK'); end
    [files path] = uigetfile('.mat',...
        'Select Tracking Files to make Movies',...
        [handles.Data.pathName, handles.Data.fileName],'MultiSelect','on');
else
    title_str = 'Select Tracking Files to make Movies';
    if ~ispc; menu(title_str,'OK'); end
    [files path] = uigetfile('.mat',...
        'Select Tracking Files to make Movies',...
        'MultiSelect','on');
end
if ~iscell(files)
    files_tmp{1} = files;
    files = files_tmp;
end

if files{1} == 0
    return
end
%Ask if the user wants to use the raw or filtered images
image2use = questdlg('Do you want to use the raw images or the filtered images','Raw or filtered','Raw','Filtered','Raw');

%Ask if user wants a 2D or 3D movie
movieType = questdlg('Do you want a 2D or 3D movie?','Movie Type','2D','3D','Cancel','2D');
if strcmp(movieType,'Cancel')
    return
end

if strcmp(movieType,'2D')
    %get the movie parameters
    defaults = {'50','4000','20', '0', '50', '5','1'};
    prompt = {'Black Level',...
        'White Level',...
        'Minimum track length to display', ...
        'Maximum time-point to display in movie (0 = all)', ...
        'Movie frame rate (1/s)',...
        'Scale bar length (um)', ...
        'Acquisition time interval (0 - no Time-stamp shown)'};
    dlgtitle = 'Movie parameters';
    MovParam = inputdlg(prompt,dlgtitle,1,defaults);
    blackLevel = str2double(MovParam{1});
    whiteLevel = str2double(MovParam{2});
    minTrkLen = str2double(MovParam{3});
    maxFrame = str2double(MovParam{4});
    movFrameRate = str2double(MovParam{5});
    scalebar_length = str2double(MovParam{6});
    timestamp_flag = str2double(MovParam{7});
    
else
    %get the movie parameters
    defaults = {'50','4000',...
        '20', ...
        '0.2',...
        '0', ...
        '50',...
        '0.94',...
        '1'};
    prompt = {'Movie Black Level','Movie White Level', ...
                        'Minimum Track Length to display', ...
                        'Acquisition time interval (s)',...
                        'Maximum Time-point to display in Movie (0 = all)', ...
                        'Movie Frame Rate (Max. 172) (1/s)'...
                        'Figure Background Graylevel',...
                        'Axes Background Graylevel',...
                        };
    dlgtitle = 'Movie parameters';
    MovParam = inputdlg(prompt,dlgtitle,1,defaults);
    blackLevel = str2double(MovParam{1});
    whiteLevel = str2double(MovParam{2});
    minTrkLen = str2double(MovParam{3});
    maxFrame = str2double(MovParam{5});
    movFrameRate = str2double(MovParam{6});
    if movFrameRate > 172
        fwarn = warndlg('Selected Frame rate exceeds maximum allowed. Setting to maximum value of 172','Frame Rate adjusted');
        waitfor(fwarn);
        movFrameRate = 172;
    end
    figGray = str2double(MovParam{7});
    axGray = str2double(MovParam{8});
    fig_bgColor = [figGray figGray figGray];
    ax_bgColor = [axGray axGray axGray];
    if fig_bgColor(1) < 0.5
        textColor = [1 1 1];
    else
        textColor = [0 0 0];
    end
    scalebar_length = 0;
    timestamp_flag = 0;
end
    


%loop through the files
for i = 1:length(files)
    IN = load(fullfile(path,files{i}));
%     frameTime = IN.Results.Parameters.Acquisition.frameTime;
    if strcmp(image2use,'Raw')
        stack = IN.Results.Data.imageStack;
    else
        stack = IN.Process.filterStack;
    end
    tracks = IN.Results.Tracking.Tracks;
    ROIpos = IN.Results.Process.ROIpos;
    pixelSize = IN.Results.Parameters.Acquisition.pixelSize;
    frameTime = IN.Results.Parameters.Acquisition.frameTime;
    minX = 1;
    maxY = stack(1).width;
    minY = 1;
    maxX = stack(1).height;

    % 
    

    if strcmp(movieType,'2D')
        
        FileNameOut = [files{i}(1:end-4),'_movie2D.mp4'];
        
        makeFlatTrackMovie(stack,tracks,ROIpos,frameTime,pixelSize,fullfile(path,FileNameOut), blackLevel,whiteLevel,minTrkLen,maxFrame,movFrameRate,minX,maxX,minY,maxY,scalebar_length,timestamp_flag);


    else
        FileNameOut = [files{i}(1:end-4),'_movie3D.mp4'];
        makePerspectiveTrackMovie(stack,tracks,frameTime,fullfile(path,FileNameOut), blackLevel,whiteLevel,minTrkLen,maxFrame,movFrameRate,minX,maxX,minY,maxY,fig_bgColor,ax_bgColor,textColor);

    end
end




% --------------------------------------------------------------------
function Untitled_8_Callback(hObject, eventdata, handles)
% hObject    handle to Untitled_8 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --------------------------------------------------------------------
function Untitled_11_Callback(hObject, eventdata, handles)
% hObject    handle to Untitled_11 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --------------------------------------------------------------------
function Untitled_12_Callback(hObject, eventdata, handles)
% hObject    handle to Untitled_12 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --------------------------------------------------------------------
function RLanalysisMenu_Callback(hObject, eventdata, handles)
% hObject    handle to RLanalysisMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%Ask the user to select the trackTable file to analyze
title_str = 'Select TrackTable file for RL analysis';
if ~ispc; menu(title_str,'OK'); end
[trackTable_file, trackTable_path] = uigetfile('*.mat','Select TrackTable file for RL analysis',pwd);

if trackTable_file ~= 0
    IN = load(fullfile(trackTable_path,trackTable_file));

    if isfield(IN,'trackTable')
        %Get parameters
        prompt = {'Lag time (frames):',...
            'Number of bins in vHC:',...
            'Minimum jump distance (um):',...
            'Maximum jump distance (um):',...
            'Filter out immobile molecules:',...
            'Maximum D for immobile (um2/s):',...
            'Minimum track length (frames):',...
            'Fitting iterations:',...
            'Min. MSD for plotting:',...
            'Max. MSD for plotting:',...
            'Number of MSD bins'};
        dlgtitle = 'RL analysis parameters';
        dims = [1 70];
        definput = {'5',...
            '200',...
            '0.002',...
            '0.4',...
            '0',...
            '0.0019',...
            '7',...
            '50000',...
            '0.0001',...
            '0.25',...
            '400'};

        acqParam  = inputdlg(prompt, dlgtitle, dims, definput);
        if isempty(acqParam)
            return
        end
        
        lagtime = str2double(acqParam{1});
        nbins = str2double(acqParam{2});
        jump_thresh = str2double(acqParam{3});
        maxBin = str2double(acqParam{4});
        filtImmobile_flag = str2double(acqParam{5});
        immobileThresh = str2double(acqParam{6});
        minTrackLength = str2double(acqParam{7});
        Niter = str2double(acqParam{8});
        MSDmin = str2double(acqParam{9});
        MSDmax = str2double(acqParam{10});
        MSDnBins = str2double(acqParam{11});

        %run the batch Richardson-Lucy algorithm
        RL_BatchTrackAnalysis(IN.trackTable,trackTable_path, lagtime, nbins, jump_thresh, maxBin, filtImmobile_flag, immobileThresh, minTrackLength, Niter, MSDmin, MSDmax, MSDnBins);


    end
end


% --------------------------------------------------------------------
function CheckSNR_batch_Callback(hObject, eventdata, handles)
% hObject    handle to CheckSNR_batch (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

set(handles.StatusText,'String','Compiling SNR data...');
drawnow
%Select the files to analyze
if isfield(handles, 'Data')
    title_str = 'Select Mat files for SNR check';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select Mat files for SNR check',...
        [handles.Data.pathName, handles.Data.fileName],'MultiSelect','on');
else
    title_str = 'Select Mat files for SNR check';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select Mat files for SNR check',...
        'MultiSelect','on');
end
if ~iscell(FileNames)
    tmp{1,1} = FileNames;
    FileNames = tmp;
end
if FileNames{1} == 0
    set(handles.StatusText,'String','Compiling SNR data...Aborted');
    drawnow
    return;
end

nFiles = length(FileNames);

if nFiles > 1
    [Tracks, ~, ~, ~, ~, Particle_SNR] = compileTracksFromFiles(FileNames,PathName,0,[],'Tracking');
    
    
else
    IN = load(fullfile(PathName,FileNames{1}));
    if isfield(IN,'trackTable')
        [Tracks, ~, ~, ~, ~, Particle_SNR] = compileTracksFromTables(IN.trackTable,0, [], 'Tracking');
    else
        [Tracks, ~, ~, ~, ~, Particle_SNR] = compileTracksFromFiles(FileNames,PathName,0,[],'Tracking');
    end
end

%rearrange the SNR values into a single column
SNR_all = [];
for i = 1:length(Particle_SNR)
    if Particle_SNR{i} ~= -1
        SNR_all = [SNR_all; Particle_SNR{i}];
    else
        %if the tracking file was generated from a older tracking software
        %it may not have the SNR values stored
        SNR_tmp = (Tracks{i}(:,6) - Tracks{i}(:,7))./sqrt(Tracks{i}(:,6));
        SNR_all = [SNR_all; SNR_tmp];

    end
end
%Calculate the fraction of SNRs less than 1.5
SNRlt1_5 = SNR_all(SNR_all<= 1.5);
fraclt1_5 = length(SNRlt1_5)./length(SNR_all);

binEdges_SNR = linspace(0,100,201);
dBin = binEdges_SNR(2) - binEdges_SNR(1);

binCents_SNR = (binEdges_SNR(1)+dBin/2):dBin:(binEdges_SNR(end)-dBin/2);
ind1_5 = find(binCents_SNR <= 1.5, 1,'last');

SNR_hist(:,1) = binCents_SNR(:);
SNR_hist(:,2) = histcounts(SNR_all,binEdges_SNR(:));

[maxBinVal, maxBin] = max(SNR_hist(:,2));

scrsz = get(0,'ScreenSize');
figure('Position',[.25*scrsz(3) .125*scrsz(4) .5*scrsz(3) .75*scrsz(4)]) ;

%Plot the histogram
bar(SNR_hist(ind1_5+1:end,1),SNR_hist(ind1_5+1:end,2),'b','EdgeColor', 'none');
hold('on');
bar(SNR_hist(1:ind1_5,1),SNR_hist(1:ind1_5,2),'r','EdgeColor', 'none');
maxPlot = SNR_hist(find(SNR_hist(:,2) ~= 0, 1,'last'),1);
xlim([0 maxPlot]);

if SNR_hist(maxBin,1) > (maxPlot - SNR_hist(maxBin,1))
    textX = 0.5;
else
    textX = SNR_hist(maxBin,1) + 0.5;
end
text(textX,maxBinVal-5,[num2str(100.*fraclt1_5,3),'% SNR < 1.5']);
xlabel('SNR');
ylabel('Counts');
title('Signal to Noise histogram for tracked particles');

assignin('base','SNR_all',SNR_all);
% num2clip(SNR_all);
msgbox({'The Array containing the SNR data';...
    'has been copied to the workspace'});

set(handles.StatusText,'String','Compiling SNR data...Done');
drawnow


% --------------------------------------------------------------------
function TrackQC_batch_Callback(hObject, eventdata, handles)
% hObject    handle to TrackQC_batch (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

set(handles.StatusText,'String','Compiling Nearest Neighbor data...');
drawnow
%Select the files to analyze
if isfield(handles, 'Data')
    title_str = 'Select Mat files for the analysis of the residence time';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select Mat files for the analysis of the residence time',...
        [handles.Data.pathName, handles.Data.fileName],'MultiSelect','on');
else
    title_str = 'Select Mat files for the analysis of the residence time';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select Mat files for the analysis of the residence time',...
        'MultiSelect','on');
end
if ~iscell(FileNames)
    tmp{1,1} = FileNames;
    FileNames = tmp;
end
if FileNames{1} == 0
    set(handles.StatusText,'String','Compiling Nearest Neighbor data...Aborted');
    drawnow
    return;
end

nFiles = length(FileNames);

if nFiles > 1
    [Tracks, ~, ~, ~, ~, ~, Track_JumpDist1, Track_nextNearestD,Particles,pixelSize,maxJump] = compileTracksFromFiles(FileNames,PathName,0,[],'Tracking');
    
else
    IN = load(fullfile(PathName,FileNames{1}));
    if isfield(IN,'trackTable')
        [Tracks, ~, ~, ~, ~, ~, Track_JumpDist1, Track_nextNearestD,Particles,pixelSize,maxJump] = compileTracksFromTables(IN.trackTable,0, [], 'Tracking');
    else
        [Tracks, ~, ~, ~, ~, ~, Track_JumpDist1, Track_nextNearestD,Particles,pixelSize,maxJump] = compileTracksFromFiles(FileNames,PathName,0,[],'Tracking');
    end
end


%rearrange the NN values into a single column
NN_all = [];
NN2_all = [];

for i = 1:length(Track_JumpDist1)
    if size(Track_nextNearestD{i},1) > 1 || Track_nextNearestD{i}(1) ~= -1
        NN_all = [NN_all; Track_JumpDist1{i}];
        NN2_all = [NN2_all; Track_nextNearestD{1}(:,2)];
    else
        %if the tracking file was generated from a older tracking software
        %it may not have the SNR values stored
        tracks_cur = Tracks{i};
        tracks_cur(:,1:2) = tracks_cur(:,1:2)./pixelSize;
        [track_nn_tmp, track_nn2_tmp] = calcTrack_NN(tracks_cur,Particles{i});

        NN_all = [NN_all; track_nn_tmp];
        NN2_all = [NN2_all; track_nn2_tmp(track_nn2_tmp > 0)];
    end
end
%create the histograms
NN_Hist(:,1) = 0.5:maxJump-0.5;
nnBinEdges = 0:maxJump;
NN_Hist(:,2) = histcounts(NN_all,nnBinEdges);

scrsz = get(0,'ScreenSize');
figure('Position',[.15*scrsz(3) .15*scrsz(4) .5*scrsz(3) .5*scrsz(4)]);

%Plot the jump distance
subplot(1,2,1);

bar(NN_Hist(:,1),NN_Hist(:,2),1.0,'b');
xlim([0, maxJump]);
xlabel('1-frame jump distance (px)');
ylabel('Counts');
title('Verification of Max. Jump Value')

%Get the fraction of 2nd nearest neighbor under the maxmimum
%jump
track_nn2 = NN2_all(NN2_all >= 0,1);

frac_nn2_ltMJ = length(track_nn2(track_nn2<= maxJump)) ./ length(track_nn2);
per_nn2_ltMJ = 100*frac_nn2_ltMJ;


NN2_Hist(:,1) = 0.5:max(NN2_all)-0.5;
nn2BinEdges = 0:max(NN2_all);
NN2_Hist(:,2) = histcounts(NN2_all,nn2BinEdges);

maxJ_bin = find(NN2_Hist(:,1) > maxJump,1,'first');

%Plot the 2nd nearest neighbor
subplot(1,2,2);

bar(NN2_Hist(maxJ_bin:end,1),NN2_Hist(maxJ_bin:end,2),'b','EdgeColor','none');
hold('on');
bar(NN2_Hist(1:maxJ_bin-1,1),NN2_Hist(1:maxJ_bin-1,2),'r','EdgeColor','none');
xlim([0,NN2_Hist(end,1)+0.5]);
text(max(NN2_all(:,1))/2,3*max(NN2_Hist(:,2))/4,[num2str(per_nn2_ltMJ,3), '% within ', num2str(maxJump), ' px']);
xlabel('Distance to 2^{nd} Nearest Neighbor (px)');
ylabel('Counts');
title({'Probabilty of two particles within Max. Jump distance'})

set(handles.StatusText,'String','Compiling Nearest Neighbor data...Done');

% num2clip(NN2_all);
% msgbox({'The Array containing the Nearest Neighbor data';...
%     'has been copied to the clipboard'});



% --------------------------------------------------------------------
function pEM_summaryTableMenu_Callback(hObject, eventdata, handles)
% hObject    handle to pEM_summaryTableMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
title_str = 'Select base directory with pEM results';
if ~ispc; menu(title_str,'OK'); end
base_dir = uigetdir(pwd,'Select base directory with pEM results');
if base_dir ~= 0
    summaryTableGen_App(base_dir,get(gcf,'Position'));
end


% --------------------------------------------------------------------
function TrackTableMerge_Callback(hObject, eventdata, handles)
% hObject    handle to TrackTableMerge (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
title_str = 'Select base directory with track tables';
if ~ispc; menu(title_str,'OK'); end
base_dir = uigetdir(pwd,'Select base directory with track tables');
if base_dir ~= 0
    MergeTrackTables_App(base_dir,get(gcf,'Position'));
end


% --------------------------------------------------------------------
function pEM_stateMovies_Callback(hObject, eventdata, handles)
% hObject    handle to pEM_stateMovies (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --------------------------------------------------------------------
function SaveToDatabase_Callback(hObject, eventdata, handles)
% hObject    handle to SaveToDatabase (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%Call the save application to set up
trackingSaveDir = handles.Profiles(handles.curProfileID).trackingSaveDir;
lastCellProtein = handles.Profiles(handles.curProfileID).lastCellProtein;
lastCondition = handles.Profiles(handles.curProfileID).lastCondition;
lastSession = handles.Profiles(handles.curProfileID).lastSession;
lastName = handles.Data.fileName;

qt_save = QuantiTrack_SaveToDatabase(trackingSaveDir,lastCellProtein,...
    lastCondition,lastSession,lastName,handles.figure1, get(gcf,'Position'));
waitfor(qt_save);

hwait = waitbar(0,'Saving Tracking Data','Name','Save');
save_vars = getappdata(handles.figure1,'QuantiTrack_SavePars');
% setappdata(handles.figure1,'QuantiTrack_SavePars',[]);
if isempty(save_vars)
    close(hwait);
    return
end
if isempty(save_vars{1})
    close(hwait);
    return
end
%update the default values
handles.Profiles(handles.curProfileID).trackingSaveDir = save_vars{1};
handles.Profiles(handles.curProfileID).lastCellProtein = save_vars{2};
handles.Profiles(handles.curProfileID).lastCondition  = save_vars{3};
handles.Profiles(handles.curProfileID).lastSession  = save_vars{4};
handles.Profiles(handles.curProfileID).lastName = [save_vars{5}, '.mat'];

FileNameOut = [save_vars{5}, '.mat'];
PathNameOut = fullfile(handles.Profiles(handles.curProfileID).trackingSaveDir,handles.Profiles(handles.curProfileID).lastCellProtein, ... 
    handles.Profiles(handles.curProfileID).lastCondition, handles.Profiles(handles.curProfileID).lastSession);

if ~isempty(save_vars{1})
    %Set up the Results structure and save the tracking file
    set(handles.StatusText,'String','Saving File to Database...');
    drawnow;
    Results.Data = handles.Data;
    Results.Parameters = handles.Parameters.Used;
    Results.Process = handles.Process;
    Results.Tracking = handles.Tracking;
    Results.Analysis = handles.Analysis;
    if isfield(handles,'PreAnalysis')
        Results.PreAnalysis = handles.PreAnalysis;
    end
    Results.isFitPSF = handles.isFitPSF;
    Results.arePeaksFiltered = handles.arePeaksFiltered;
    
    
    Version = 1.0;
    save(fullfile(PathNameOut, FileNameOut), 'Version','Results', '-v7.3');
    
    trackTable = generateTrackTable(Results,handles.Profiles(handles.curProfileID));
    tt_saveLoc = fullfile(handles.Profiles(handles.curProfileID).trackingSaveDir,handles.Profiles(handles.curProfileID).lastCellProtein);

    %Check if there is an existing trackTable for this cell/protein
    preExistingTrackTable = dir(fullfile(tt_saveLoc,'trackTable*'));
    waitbar(0.5,hwait,'Saving Tracking Data','Name','Save');
    if ~isempty(preExistingTrackTable)
        input = load(fullfile(tt_saveLoc,preExistingTrackTable(1).name));
        t = input.trackTable;
        last_cellID = t.cellID(height(t));
        last_trackID = t.trackID{height(t)}(end);
        last_movieID = t.movieID(height(t));

        trackTable.cellID = trackTable.cellID + last_cellID;
        trackTable.movieID = trackTable.movieID + last_movieID;
        for i = 1:height(trackTable)
            trackTable.trackID{i} = trackTable.trackID{i} + last_trackID;
        end

        trackTable = [t; trackTable];
        save(fullfile(tt_saveLoc,preExistingTrackTable(1).name),'trackTable','-v7.3');
    else
        savename  = sprintf('trackTable_%s_%s.mat', handles.Profiles(handles.curProfileID).lastCellProtein, ...
            datestr(now, 'yyyy-mm-dd_THHMM'));
        save(fullfile(tt_saveLoc,savename),'trackTable','-v7.3');

    end
    waitbar(1,hwait,'Saving Tracking Data','Name','Save');
    %save the last used cell/protein, condition and session
    Profiles = handles.Profiles;
    lastProfile = handles.curProfileID;
    QT_location = getQuantiTrackLoc();
    
    Profiles(lastProfile).lastCellProtein = lastCellProtein;
    Profiles(lastProfile).lastCondition = lastCondition;
    Profiles(lastProfile).lastSession = lastSession;
    Profiles(lastProfile).lastName = lastName;

    save(fullfile(QT_location,'QuantiTrack_localDefaults.mat'), 'Profiles','lastProfile');
    

    set(handles.StatusText,'String','Saving File to Database...Done');
    drawnow;

end
%clear the preprocessing data stored by appdata
setappdata(0,'QuantiTrack_SavePars',[]);
close(hwait);
guidata(hObject,handles);





function exposureTime_edit_Callback(hObject, eventdata, handles)
% hObject    handle to exposureTime_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of exposureTime_edit as text
%        str2double(get(hObject,'String')) returns contents of exposureTime_edit as a double
handles.Parameters.Acquisition.exposureTime = str2double(get(hObject,'String'));
if handles.Parameters.Acquisition.exposureTime ~= handles.Parameters.DefAcquisition.exposureTime
    set(handles.UpdateDefaultButton,'Enable','on');
end
% Update handles structure
guidata(hObject, handles);


% --- Executes during object creation, after setting all properties.
function exposureTime_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to exposureTime_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --------------------------------------------------------------------
function EditProfileMenu_Callback(hObject, eventdata, handles)
% hObject    handle to EditProfileMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
QT_location = getQuantiTrackLoc();
paramTab = 1; %Opens it in the Acquisition tab
profileEditor_gui = QuantiTrack_SetParams_App(handles.figure1, handles.Profiles,...
    handles.curProfileID,QT_location, paramTab, get(gcf,'Position'));

waitfor(profileEditor_gui);

%Retrieve the preprocessing results
OUTvars = getappdata(handles.figure1,'QuantiTrackParamEditorVals');
if ~isempty(OUTvars)
    handles.Profiles = OUTvars{1};
    handles.curProfileID = OUTvars{2};
    
    %update the values
    handles = setParamValues(handles);
    
    QT_location = getQuantiTrackLoc();
    
    Profiles = handles.Profiles;
    lastProfile = handles.curProfileID;
        
    save(fullfile(QT_location,'QuantiTrack_localDefaults.mat'), 'Profiles', 'lastProfile');
end

guidata(hObject,handles);



% --------------------------------------------------------------------
function ParallelUseSelect_Callback(hObject, eventdata, handles)
% hObject    handle to ParallelUseSelect (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

curText = get(hObject,'Text');
if strcmp(curText,'Use Parallel Computing')
    handles.useParallel = 1;
    set(handles.StatusText,'String','Starting parallel pool...');
    drawnow;

    parpool;
    set(hObject,'Text','Use Serial Computing');
    set(handles.StatusText,'String','Starting parallel pool...Done');
    drawnow;
elseif strcmp(curText,'Use Serial Computing')
    handles.useParallel = 0;
    set(handles.StatusText,'String','Closing parallel pool...');
    drawnow;

    delete(gcp('nocreate'));
    set(hObject,'Text','Use Parallel Computing');
    set(handles.StatusText,'String','Closing parallel pool...Done');
    drawnow;
end
guidata(hObject,handles);
drawnow;



% --- Executes on selection change in ProfilePopup.
function ProfilePopup_Callback(hObject, eventdata, handles)
% hObject    handle to ProfilePopup (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns ProfilePopup contents as cell array
%        contents{get(hObject,'Value')} returns selected item from ProfilePopup
value = get(hObject,'Value');

nProfiles = length(handles.Profiles);

if value > nProfiles % 'New...' selected
    QT_location = getQuantiTrackLoc();
    paramTab = 1; %Opens with Acquisition tab
    profileEditor_gui = QuantiTrack_SetParams_App(handles.figure1,handles.Profiles,...
        value,QT_location, paramTab, get(gcf,'Position'));

    waitfor(profileEditor_gui);

    %Retrieve the preprocessing results
    OUTvars = getappdata(handles.figure1,'QuantiTrackParamEditorVals');
    handles.Profiles = OUTvars{1};
    handles.curProfileID = OUTvars{2};
    
    
else
    handles.curProfileID = value;
    
    
    %check if the tracking database exists
    curD = pwd;
    try cd(handles.Profiles(handles.curProfileID).trackingSaveDir)
    catch ME
        if (strcmp(ME.identifier,'MATLAB:cd:NonExistentFolder'))
            title_str = ['Select the Location where all Tracking ' ...
            'files will be saved'];
            if ~ispc; menu(title_str,'OK'); end
            trackingSaveDir = uigetdir(pwd,['Select the Location where all Tracking ' ...
            'files will be saved']);
            handles.Profiles(handles.curProfileID).trackingSaveDir = trackingSaveDir;
            
        end

    end
    cd(curD);
    Profiles = handles.Profiles;
    lastProfile = handles.curProfileID;
    QT_location = getQuantiTrackLoc();
    save(fullfile(QT_location,'QuantiTrack_localDefaults.mat'), 'Profiles', 'lastProfile');

end
handles = setParamValues(handles);

guidata(hObject,handles);

% --- Executes during object creation, after setting all properties.
function ProfilePopup_CreateFcn(hObject, eventdata, handles)
% hObject    handle to ProfilePopup (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --------------------------------------------------------------------
function LAP_setParamsMenu_Callback(hObject, eventdata, handles)
% hObject    handle to LAP_setParamsMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
QT_location = getQuantiTrackLoc();
paramTab = 5; %Opens with LAP Tracking tab
profileEditor_gui = QuantiTrack_SetParams_App(handles.figure1, handles.Profiles,...
    handles.curProfileID,QT_location, paramTab, get(gcf,'Position'));

waitfor(profileEditor_gui);

%Retrieve the preprocessing results
OUTvars = getappdata(handles.figure1,'QuantiTrackParamEditorVals');
if ~isempty(OUTvars)
    handles.Profiles = OUTvars{1};
    handles.curProfileID = OUTvars{2};
    
    handles = setParamValues(handles);
end

% Update handles structure
guidata(hObject, handles);

% --------------------------------------------------------------------
function MTT_setParamsMenu_Callback(hObject, eventdata, handles)
% hObject    handle to MTT_setParamsMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
QT_location = getQuantiTrackLoc();
paramTab = 6; %Opens with MTT Tracking tab
profileEditor_gui = QuantiTrack_SetParams_App(handles.figure1, handles.Profiles,...
    handles.curProfileID,QT_location, paramTab, get(gcf,'Position'));

waitfor(profileEditor_gui);

%Retrieve the preprocessing results
OUTvars = getappdata(handles.figure1,'QuantiTrackParamEditorVals');
handles.Profiles = OUTvars{1};
handles.curProfileID = OUTvars{2};

handles = setParamValues(handles);

% Update handles structure
guidata(hObject, handles);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function handles = setParamValues(handles)
Profiles = handles.Profiles;
lastProfile = handles.curProfileID;

%set the dropdown contents & value
%update the profile options
nProfiles = length(handles.Profiles);
profile_names = cell(nProfiles+1,1);
for i = 1:nProfiles
    profile_names{i,:} = handles.Profiles(i).Name;
end
profile_names{nProfiles+1,:} = 'New...';
set(handles.ProfilePopup,'String',profile_names)
set(handles.ProfilePopup,'Value',lastProfile);
set(handles.ProfilePopup,'Value',lastProfile);

% Parameters regarding the acquisition
handles.Parameters.Acquisition.pixelSize = Profiles(lastProfile).pixelSize;
handles.Parameters.Acquisition.exposureTime = Profiles(lastProfile).exposureTime;
handles.Parameters.Acquisition.frameTime = Profiles(lastProfile).frameTime;
handles.Parameters.Acquisition.NA = Profiles(lastProfile).objNA;
handles.Parameters.Acquisition.EmWavelength = Profiles(lastProfile).lambda;

%Store the default paramaters in the handles structure
handles.Parameters.DefAcquisition.pixelSize = Profiles(lastProfile).pixelSize;
handles.Parameters.DefAcquisition.exposureTime = Profiles(lastProfile).exposureTime;
handles.Parameters.DefAcquisition.frameTime = Profiles(lastProfile).frameTime;
handles.Parameters.DefAcquisition.NA = Profiles(lastProfile).objNA;
handles.Parameters.DefAcquisition.EmWavelength = Profiles(lastProfile).lambda;

set(handles.pixelSizeNM_edit,'String',num2str(handles.Parameters.Acquisition.pixelSize*1000));
set(handles.exposureTime_edit,'String',num2str(handles.Parameters.Acquisition.exposureTime));
set(handles.frameTime_edit,'String',num2str(handles.Parameters.Acquisition.frameTime));
set(handles.NAedit,'String',num2str(handles.Parameters.Acquisition.NA));
set(handles.lambda_nm_edit,'String',num2str(handles.Parameters.Acquisition.EmWavelength*1000));

% Parameters regarding the track checking
handles.Parameters.discardCheck = Profiles(lastProfile).ShortestTrack;

% Parameters regarding the Analysis
handles.Parameters.Analysis.JHistBinSize = Profiles(lastProfile).JHistBinSize;
handles.Parameters.Analysis.JHistMaxFrameN = Profiles(lastProfile).JHistMaxFrameN;
handles.Parameters.Analysis.MSD_fit_Threshold= Profiles(lastProfile).MSD_fit_Threshold;
handles.Parameters.Analysis.Anisotropy_binT = Profiles(lastProfile).Anisotropy_binT;
handles.Parameters.Analysis.Anisotropy_binD = Profiles(lastProfile).Anisotropy_binD;
handles.Parameters.Analysis.Anisotropy_bootIter = Profiles(lastProfile).Anisotropy_bootIter;

%Parameters regarding the identification of bound molecules
handles.Parameters.Bound.ThreshL = Profiles(lastProfile).ThreshL;
handles.Parameters.Used.Bound.ThreshL = Profiles(lastProfile).ThreshL;
handles.Parameters.Bound.ThreshH = Profiles(lastProfile).ThreshH;
handles.Parameters.Used.Bound.ThreshH = Profiles(lastProfile).ThreshH;
handles.Parameters.Bound.minBoundFrames = Profiles(lastProfile).minBoundFrames;
handles.Parameters.Used.Bound.minBoundFrames = Profiles(lastProfile).minBoundFrames;

%Parameters for automatic ROI detection
handles.Parameters.autoROI.morphRadius = Profiles(lastProfile).autoROI_params.Morphradius;
handles.Parameters.autoROI.filtWindow = Profiles(lastProfile).autoROI_params.filtWindow;
handles.Parameters.autoROI.ROIradius = Profiles(lastProfile).autoROI_params.ROIradius;
handles.Parameters.autoROI.sumTH = Profiles(lastProfile).autoROI_params.sumTH;
handles.Parameters.autoROI.indTH = Profiles(lastProfile).autoROI_params.indTH;


% --------------------------------------------------------------------
function CalcBoundParamsMenu_Callback(hObject, eventdata, handles)
% hObject    handle to CalcBoundParamsMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% Select multiple Files to open;

if isfield(handles, 'Data')
    title_str = 'Select Mat files for the analysis of the residence time';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select Mat files for the analysis of the residence time',...
        [handles.Data.pathName, handles.Data.fileName],'MultiSelect','on');
else
    title_str = 'Select Mat files for the analysis of the residence time';
    if ~ispc; menu(title_str,'OK'); end
    [FileNames,PathName] = uigetfile('.mat',...
        'Select Mat files for the analysis of the residence time',...
        'MultiSelect','on');
end
if ~iscell(FileNames)
    if FileNames == 0
        FileNames = [];
    end
end
if ~isempty(FileNames)
    % if isfield(handles.Parameters, 'Used') && isfield(handles.Parameters.Used, 'Bound')
    %     if isfield(handles.Parameters.Used,'Analysis')
    %         JHistBinSize = handles.Parameters.Used.Analysis.JHistBinSize;
    %         JHistMaxFrameN = handles.Parameters.Used.Analysis.JHistMaxFrameN;
    %     else
    %         JHistBinSize = handles.Parameters.Analysis.JHistBinSize;
    %         JHistMaxFrameN = handles.Parameters.Analysis.JHistMaxFrameN;
    %     end
    %     maxJump = 12.*...
    %         handles.Parameters.Used.Acquisition.pixelSize;
    %     defPar(1) = handles.Parameters.Used.Acquisition.frameTime;
    % 
    % 
    % else
    JHistBinSize = handles.Parameters.Analysis.JHistBinSize;
    JHistMaxFrameN = handles.Parameters.Analysis.JHistMaxFrameN;
    maxJump = 12*handles.Parameters.Acquisition.pixelSize;

    defPar(1) = handles.Parameters.Acquisition.frameTime;
    % end
    defPar(2) = 0.01; %Probability Threshold
    defPar(3) = 0.5; %Diffusion Coefficient for free molecules
    % Get a dialog input to set the parameters;

    defaults = {num2str(defPar(1)), num2str(defPar(2)), ...
        num2str(defPar(3))};

    prompt = {'Frame Time [s]',...
        'Probability Threshold',...
        'Diffusion Coefficient of Free molecules [um^2/s]'};

    dlgtitle = 'Parameters for histogram of displacements';
    AnalysisParam = inputdlg(prompt,dlgtitle, 1, defaults);
    if ~isempty(AnalysisParam)
        frameTime = str2double(AnalysisParam{1});
        ProbTh = str2double(AnalysisParam{2});
        D_free = str2double(AnalysisParam{3});

        binEdges = 0:JHistBinSize:maxJump;
    
        % If only one file has been selected change the fileNames variable
        % to a cell array
    
        if ~iscell(FileNames)
            FileNames = {FileNames};
        end
    
        nFiles = length(FileNames);
        %if we have only 1 file it will likely be a trackTable
        if nFiles == 1
            IN = load(fullfile(PathName,FileNames{1}));
            if isfield(IN,'trackTable')
                [Tracks, NParticles, ROIChoice] = compileTracksFromTables(...
                    IN.trackTable,0,...
                    [],...
                    'Tracking');
            else
                [Tracks, NParticles, ROIChoice] = compileTracksFromFiles(...
                    FileNames,PathName,0,...
                    [],...
                    'Tracking');
            end
        else %if more than one file is selected it should be tracking files
            [Tracks, NParticles, ROIChoice] = compileTracksFromFiles(...
                FileNames,PathName,0,...
                [],...
                'Tracking');
        end
    
    
        hwait = waitbar(0,'Compiling Jump Histogram','Name','Calculating Bound Parameters');
        for i = 1:nFiles
            
            [app.tlist, app.rlist, JDH_tmp(:,:,i),jd1{i}] = calculateJDH(Tracks{i},JHistMaxFrameN , binEdges,frameTime);
            waitbar(i/nFiles,hwait);
    
        end
    
    
        close(hwait);
        % Accumulate Jump Histogram
        JDH_tmp = sum(JDH_tmp, 3);
        %Calculate rmin (minimum frame-to-frame displacement for bound particles)
        %This is only accurate when analyzing stably bound molecules

        S1 = sum(JDH_tmp(1,:));
        C1 = cumsum(JDH_tmp(1,:));
        rmin_ind = find(C1 >= (1 - ProbTh)*S1, 1, 'first');
        rmin = app.rlist(rmin_ind);

        % calculate Nmin using the above rmin, and the given frameTime
        % This is only accurate when analyzing stably bound molecules
        [Nmin,~] = calculateNmin(rmin,frameTime,D_free,ProbTh);

        % Calculate rmax
        if Nmin <= size(JDH_tmp,1)
            S2 = sum(JDH_tmp(Nmin,:));
            C2 = cumsum(JDH_tmp(Nmin,:));
            rmax_ind = find(C2 >= (1-ProbTh)*S2,1,'first');
            rmax = app.rlist(rmax_ind);
        else
            rmax = NaN;
        end
        Profiles = handles.Profiles;
        lastProfile = handles.curProfileID;
        Profiles(lastProfile).ThreshL = rmin;
        Profiles(lastProfile).minBoundFrames = Nmin;
        Profiles(lastProfile).ThreshH = rmax;
        handles.Profiles = Profiles;
        handles.curProfileID = lastProfile;

        handles = setParamValues(handles);
        msgbox('Bound Parameters updated for current Profile','Bound Parameters');
        
        QT_location = getQuantiTrackLoc();

       

        save(fullfile(QT_location,'QuantiTrack_localDefaults.mat'), 'Profiles', 'lastProfile');

    end
end
guidata(hObject,handles);


% --------------------------------------------------------------------
function fullBatchTrackingMenu_Callback(hObject, eventdata, handles)
% hObject    handle to fullBatchTrackingMenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

Profiles = handles.Profiles;
lastProfile = handles.curProfileID;
%populate the parameters from the values in the main window
%Particles
defParams.filtOptions = get(handles.filterTypePopup,'String');
defParams.filtVal = get(handles.filterTypePopup,'Value');


defParams.lpThresh = str2double(get(handles.lpEdit,'String'));
defParams.hpThresh = str2double(get(handles.hpEdit,'String'));
defParams.IntThresh = str2double(get(handles.thresholdEdit,'String'));
defParams.windowSz = str2double(get(handles.windowEdit,'String'));

%Tracking
defParams.trackOptions = get(handles.TrackingMethodPopup,'String');
defParams.trackVal = get(handles.TrackingMethodPopup,'Value');

defParams.maxJump = str2double(get(handles.jumpEdit,'String'));
defParams.shTrack = str2double(get(handles.shTrackEdit,'String'));
defParams.gaps = str2double(get(handles.gapsCheck,'String'));

QuantiTrack_BatchTracking_App(Profiles, lastProfile, defParams, handles.useParallel, get(gcf,'Position'))

function JDH_Open_Callback(hObject, eventdata, handles)
% hObject    handle to JDH_Open_Callback (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
AnalyzeJumpHistogram_App();

function ImportImageJROIs_Callback(hObject, eventdata, handles)
% hObject    handle to ImportImageJROIs_Callback (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

set(handles.StatusText,'String','Importing ROIs...');
drawnow;
%Check if ROI data already exists
if isfield(handles.Process,'ROIpos')
    dlgout = questdlg('Existing ROI data, how to proceed?','Import ROIs','Append', 'Overwrite','Cancel','Cancel');
    if strcmp(dlgout,'Cancel')
        return
    elseif strcmp(dlgout,'Append')
        firstROInum = length(handles.Process.ROIpos) + 1;
    else
        firstROInum = 1;

    end
else
    dlgout = 'Overwrite';
    firstROInum = 1;
end

if isfield(handles.Data,'pathName')
    defPath = handles.Data.pathName;
else
    defPath = pwd;
end

% select the zip file containing the ROIs from ImageJ
title_str = 'Select ImageJ ROI file';
if ~ispc; menu(title_str,'OK'); end
[zipName,zipLocation] = uigetfile('*.zip','Select ImageJ ROI file',defPath,'MultiSelect','off');

if zipName == 0
    return
else
    ROIzipfile = fullfile(zipLocation,zipName);
end
imgSize = [handles.Data.imageStack(1).height handles.Data.imageStack(1).width];

[ROIpos, ROIimage,ROIlabel] = QT_importROIs_ImageJ(ROIzipfile,imgSize,firstROInum);

if strcmp(dlgout,'Append')
    handles.Process.ROIpos = [handles.Process.ROIpos; ROIpos];
    handles.Process.ROIlabel = [handles.Process.ROIlabel; ROIlabel];
    handles.Process.ROIimage = [handles.Process.ROIimage; ROIimage];
else
    handles.Process.ROIpos = ROIpos;
    handles.Process.ROIlabel = ROIlabel;
    handles.Process.ROIimage = ROIimage;
end

set(handles.ROIList,'String',handles.Process.ROIlabel);
set(handles.ROIList,'Value',1);
if size(handles.Process.ROIpos,2) > 1
    ROI = handles.Process.ROIpos(:,handles.Current.Ix);
else
    ROI = handles.Process.ROIpos(:,1);
end

set(handles.ROIClassCur_text,'String','Not Defined');

plotROI(ROI, handles.axes1);
set(handles.StatusText,'String','Importing ROIs...Done');
set(handles.CopyROI,'Enable','on');
set(handles.roiRemovePush,'Enable','on');
set(handles.roiNamePush,'Enable','on');
set(handles.ROIareas2clip_menu,'Enable','on');
set(handles.ChangeROIClass,'Enable','on');

for i = 1:size(handles.Process.ROIimage,1)
    for j = 1:size(handles.Process.ROIimage,2)
        handles.Process.ROIarea_px(i,j) = sum(sum(handles.Process.ROIimage{i,j}));
    end
end


if isfield(handles.Process,'filterStack')
    set(handles.findpeakButton,'Enable','on');
    set(handles.DetectThreshScan,'Enable','on');
end
drawnow;

guidata(hObject,handles);

function SpotOnRun_Callback(hObject, eventdata, handles)
% Select multiple Files to open;
trackSaveDir = handles.Profiles(handles.curProfileID).trackingSaveDir;

% if isfield(handles, 'Data')
title_str = 'Select trackTable file for the analysis with Spot On';
if ~ispc; menu(title_str,'OK'); end
[FileName,PathName] = uigetfile('.mat',...
    'Select trackTable file for the analysis with Spot On',...
    trackSaveDir,'MultiSelect','off');
% else
%     [FileNames,PathName] = uigetfile('.mat',...
%         'Select Mat files for the analysis of the residence time',...
%         'MultiSelect','on');
% end
if ~iscell(FileName)
    if FileName == 0
        FileName = [];
    end
end
% if FileName ~= 0

defFrameTime = str2double(get(handles.frameTime_edit,'String'));
SpotOn_Parameters_App(PathName,FileName,handles.useParallel,get(gcf,'Position'));

% end

guidata(hObject,handles);

function DetThreshScan_Callback(hObject, eventdata, handles)
% Force the user to verify the Acquisition parameters
verAns = questdlg('Please verify that the Acquisition Parameters are valid','Parameter Verification','Continue','Cancel','Continue');
if strcmp(verAns,'Cancel')
    return
end


defPar(1) = 100;
defPar(2) = 500;
defPar(3) = 50;


defaults = {num2str(defPar(1)), num2str(defPar(2)), num2str(defPar(3))};
prompt = {'Minimum Threshold in scan',...
    'Maximum Threshold in scan',...
    'Step size for scan'};
dlgtitle = 'Parameters for Threshold scan';
detectionParam = inputdlg(prompt,dlgtitle, 1, defaults);


detParam.hiBP = str2double(get(handles.hpEdit,'String'));
detParam.windowSz = str2double(get(handles.windowEdit,'String'));
detParam.loThresh = str2double(detectionParam{1});
detParam.hiThresh = str2double(detectionParam{2});
detParam.ThStepSize = str2double(detectionParam{3});
detParam.useParallel = handles.useParallel;


imgParam.pxSize = handles.Parameters.Acquisition.pixelSize;
imgParam.objNA = handles.Parameters.Acquisition.NA;
imgParam.lambda =handles.Parameters.Acquisition.EmWavelength;

ks_stat = QT_particleThresholdScan(handles.Data.imageStack,handles.Process.filterStack,handles.Process.ROIimage,imgParam,detParam,1);


guidata(hObject,handles);