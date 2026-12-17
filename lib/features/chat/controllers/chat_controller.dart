import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/models/media_file_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/models/message_body.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/models/chat_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/models/message_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/chat/domain/services/chat_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/api_checker.dart';
import 'package:flutter_sixvalley_ecommerce/helper/date_converter.dart';
import 'package:flutter_sixvalley_ecommerce/helper/image_size_checker.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';
import 'package:get_thumbnail_video/index.dart';
import 'package:get_thumbnail_video/video_thumbnail.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

enum SenderType {
  customer,
  seller,
  admin,
  deliveryMan,
  unknown
}

class ChatController extends ChangeNotifier {
  final ChatServiceInterface? chatServiceInterface;
  ChatController({required this.chatServiceInterface});

  File? _imageFile;
  File? get imageFile => _imageFile;
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  int _userTypeIndex = 0;
  int get userTypeIndex => _userTypeIndex;

  ChatModel? chatModel;
  ChatModel? deliverymanChatModel;

  ChatModel? searchChatModel;
  ChatModel? searchDeliverymanChatModel;

  bool sellerChatCall= false;
  bool deliveryChatCall= false;

  bool _isActiveSuffixIcon = false;
  bool get isActiveSuffixIcon => _isActiveSuffixIcon;

  bool _isSearchComplete = false;
  bool get isSearchComplete => _isSearchComplete;

  bool _pickedFIleCrossMaxLimit = false;
  bool get pickedFIleCrossMaxLimit => _pickedFIleCrossMaxLimit;

  bool _pickedFIleCrossMaxLength = false;
  bool get pickedFIleCrossMaxLength => _pickedFIleCrossMaxLength;

  bool _singleFIleCrossMaxLimit = false;
  bool get singleFIleCrossMaxLimit => _singleFIleCrossMaxLimit;

  List<PlatformFile>? pickedFiles;

  String _onImageOrFileTimeShowID = '';
  String get onImageOrFileTimeShowID => _onImageOrFileTimeShowID;

  bool _isClickedOnImageOrFile = false;
  bool get isClickedOnImageOrFile => _isClickedOnImageOrFile;

  bool _isClickedOnMessage = false;
  bool get isClickedOnMessage => _isClickedOnMessage;

  String _onMessageTimeShowID = '';
  String get onMessageTimeShowID => _onMessageTimeShowID;

  bool _isSending = false;
  bool get isSending => _isSending;




  String _chatType(int? userType) => userType != null
      ? (userType == 0 ? 'delivery-man' : 'seller')
      : (_userTypeIndex == 0 ? 'delivery-man' : 'seller');

  Future<void> getChatList( int offset, {bool reload = true, int? userType}) async {
    if(reload){
      notifyListeners();
    }

    if(offset == 1){
      if(offset == 1 && userType == 0){
        deliverymanChatModel = null;
      }else if (offset == 1 && userType == 1) {
        chatModel = null;
      }
      if(userType == null){
        notifyListeners();
      }
    }

    ApiResponseModel apiResponse = await chatServiceInterface!.getChatList(_chatType(userType), offset);
    _applyChatListResponse(apiResponse, offset, userType);
    // if(userType == null){
      notifyListeners();
    // }
  }

  void _applyChatListResponse(ApiResponseModel apiResponse, int offset, int? userType) {
    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      if(offset == 1){
        _replaceChatList(apiResponse, userType);
      }else{
        _appendChatList(apiResponse, userType);
      }
    } else {
      ApiChecker.checkApi( apiResponse);
    }
  }

  void _replaceChatList(ApiResponseModel apiResponse, int? userType) {
    if(userType == 0) {
      deliverymanChatModel = null;
      deliverymanChatModel = ChatModel.fromJson(apiResponse.response!.data);
    }else {
      chatModel = null;
      chatModel = ChatModel.fromJson(apiResponse.response!.data);
    }
  }

  void _appendChatList(ApiResponseModel apiResponse, int? userType) {
    if(userType == 0) {
      deliverymanChatModel?.chat?.addAll(ChatModel.fromJson(apiResponse.response!.data).chat!);
      deliverymanChatModel?.offset  = (ChatModel.fromJson(apiResponse.response!.data).offset!);
      deliverymanChatModel?.totalSize  = (ChatModel.fromJson(apiResponse.response!.data).totalSize!);
    } else {
      chatModel?.chat?.addAll(ChatModel.fromJson(apiResponse.response!.data).chat!);
      chatModel?.offset  = (ChatModel.fromJson(apiResponse.response!.data).offset!);
      chatModel?.totalSize  = (ChatModel.fromJson(apiResponse.response!.data).totalSize!);
    }
  }

  Future<void> searchChat(BuildContext context, String search, int userIndex) async {
    _isLoading = true;
    searchChatModel = null;
    searchDeliverymanChatModel = null;

    notifyListeners();
    ApiResponseModel apiResponse = await chatServiceInterface!.searchChat(userIndex == 0? 'seller' : 'delivery-man', search);
    if (apiResponse.response != null && apiResponse.response?.statusCode == 200 && apiResponse.response is !List) {
      if(userIndex == 0) {
        searchChatModel = null;
        searchChatModel = ChatModel(totalSize: 1, limit: '10', offset: '1', chat: []);

        apiResponse.response!.data.forEach((chat) => searchChatModel!.chat!.add(Chat.fromJson(chat)));
        searchChatModel?.chat = searchChatModel!.chat;
      } else {
        searchDeliverymanChatModel = null;
        searchDeliverymanChatModel = ChatModel(totalSize: 1, limit: '10', offset: '1', chat: []);

        apiResponse.response!.data.forEach((chat) => searchDeliverymanChatModel!.chat!.add(Chat.fromJson(chat)));
        searchDeliverymanChatModel?.chat = searchDeliverymanChatModel!.chat;
      }
    } else {
      _isLoading = false;
      ApiChecker.checkApi( apiResponse);
    }

    _isLoading = false;
    _isSearchComplete = true;

    notifyListeners();
  }


  MessageModel? messageModel;

  Future<void> getMessageList(BuildContext context, int? id, int offset, {bool reload = true, int? userType}) async {
    if(reload){
      messageModel = null;
    }
    _isLoading = true;
    ApiResponseModel apiResponse = await chatServiceInterface!.getMessageList(userType != null ? userType == 0 ? 'delivery-man' : 'seller' : _userTypeIndex == 0? 'delivery-man' : 'seller', id, offset);
    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {

      final model = MessageModel.fromJson(apiResponse.response?.data);

      if(offset == 1){
        messageModel = model;

      } else{

        messageModel?.totalSize =  model.totalSize;
        messageModel?.offset =  model.offset;
        messageModel?.limit =  model.limit;
        messageModel?.message?.addAll(model.message ?? []) ;

      }
    } else {
      _isLoading = false;
      ApiChecker.checkApi( apiResponse);
    }
    _isLoading = false;
    notifyListeners();
  }



  Future<http.StreamedResponse> sendMessage(MessageBody messageBody,{int? userType}) async {
    _isSending = true;
    notifyListeners();

    http.StreamedResponse response = await chatServiceInterface!.sendMessage(messageBody, userType != null ? userType == 0 ? 'delivery-man' : 'seller' : _userTypeIndex == 0? 'delivery-man' : 'seller', getXFileFromMediaFileModel(pickedMediaStored ?? []) ?? [], pickedFiles ?? []);

    if (response.statusCode == 200) {
      getMessageList(Get.context!, messageBody.id, 1, reload: false, userType: userType);
      getChatList(1, userType: userType);
      _pickedImageFiles = [];
      pickedMediaStored = [];
    }

    _pickedImageFiles = [];
    pickedMediaStored = [];
    pickedFiles = [];

    _isSending = false;

    notifyListeners();
    return response;
  }


  Future<ApiResponseModel> seenMessage(BuildContext context, int? sellerId, int? deliveryId) async {
    ApiResponseModel apiResponse = await chatServiceInterface!.seenMessage(_userTypeIndex == 0? sellerId!: deliveryId!, _userTypeIndex == 0? 'delivery-man' : 'seller');
    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      // await getChatList(1);
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
    return apiResponse;
  }


  void setUserTypeIndex(BuildContext context, int index, {bool searchActive = false, bool isUpdate = true}) {
    _userTypeIndex = index;
    if(!searchActive){
      // getChatList(1);
    }

    if(isUpdate){
      notifyListeners();
    }
  }

  List <PlatformFile> _pickedImageFiles =[];
  List <PlatformFile>? get pickedImageFile => _pickedImageFiles;
  List <MediaFileModel>?  pickedMediaStored = [];

  void pickMultipleMedia(bool isRemove,{int? index, bool openCamera = false}) async {
    _pickedFIleCrossMaxLimit = false;
    _pickedFIleCrossMaxLength = false;
    ConfigModel? configModel = Provider.of<SplashController>(Get.context!, listen: false).configModel;

    if(isRemove) {
      if(index != null){
        pickedMediaStored?.removeAt(index);
      }
    } else if(openCamera) {
      await _pickCameraImage();
    } else {
      await _pickMultipleFiles(configModel);
    }

    _pickedFIleCrossMaxLength = _isMediaCrossMaxLen();
    _pickedFIleCrossMaxLimit =  await _isCrossMediaMaxLimit();

    notifyListeners();
  }

  Future<void> _pickCameraImage() async {
    final XFile? pickedImage = await ImageValidationHelper.validateAndPickImage(
        source: ImageSource.gallery,
        context: Get.context!,
        imageQuality: AppConstants.imageQuality, maxWidth: 400
    );

    if(pickedImage != null) {
      pickedMediaStored?.add(MediaFileModel(file: pickedImage, thumbnailPath: pickedImage.path, isVideo: false));
    }
  }

  Future<void> _pickMultipleFiles(ConfigModel? configModel) async {
    final filePickerResult = await FilePicker.pickFiles(
      type: FileType.custom,
      allowMultiple: true,
      allowedExtensions: [
        ...AppConstants.imageExtensions,
        ...AppConstants.videoExtensions,
      ],
    );

    _pickedImageFiles = filePickerResult;
    List<PlatformFile> validatedFiles = [];
    bool hasInvalidFile = false;

    for (var file in _pickedImageFiles) {
      if (
      [
        ...AppConstants.imageExtensions,
        ...AppConstants.videoExtensions,
      ].contains(file.extension?.toLowerCase())) {
        validatedFiles.add(file);
      } else {
        hasInvalidFile = true;
      }
    }

    if (hasInvalidFile) {
      showCustomSnackBarWidget('${getTranslated('invalid_file_type', Get.context!)} ', Get.context!, snackBarType: SnackBarType.error);
    }

    for (PlatformFile file in validatedFiles) {
      await _addPickedMediaFile(file, configModel);
    }
  }

  Future<void> _addPickedMediaFile(PlatformFile file, ConfigModel? configModel) async {
    if (isVideoExtension(file.path ?? '')) {
      double size =  await ImageValidationHelper.getImageSizeFromXFile(file.xFile);

      final thumbnailPath = await generateThumbnail(file.path ?? '');
      if (thumbnailPath != null && size <= (configModel?.systemGeneralFileUploadMaxSize ?? AppConstants.maxSizeOfASingleFile)) {
        pickedMediaStored?.add(MediaFileModel(file: file.xFile, thumbnailPath: thumbnailPath, isVideo: true));
      } else {
        showCustomSnackBarWidget('${getTranslated('maximum_file_size', Get.context!)} ${(configModel?.systemImageFileUploadMaxSize ?? AppConstants.fileImageMaxLimit)}MB', Get.context!, snackBarType: SnackBarType.warning);
      }
    } else {
      double value =  await ImageValidationHelper.getImageSizeFromXFile(file.xFile);

      if(value > (configModel?.systemImageFileUploadMaxSize ?? AppConstants.fileImageMaxLimit)) {
        showCustomSnackBarWidget('${getTranslated('maximum_image_size', Get.context!)} ${(configModel?.systemImageFileUploadMaxSize ?? AppConstants.fileImageMaxLimit)}MB', Get.context!, snackBarType: SnackBarType.warning);
      } else {
        pickedMediaStored?.add(MediaFileModel(
          file: file.xFile,
          thumbnailPath: file.path,
          isVideo: false,
          isSvg: file.extension == 'svg',
        ));
      }
    }
  }

  Future<bool> _isCrossMediaMaxLimit() async =>
      await ImageValidationHelper.getMultipleImageSizeFromXFile(getXFileFromMediaFileModel(pickedMediaStored ?? []) ?? []) > AppConstants.maxLimitOfFileSentINConversation;

  bool _isMediaCrossMaxLen() => pickedMediaStored!.length > AppConstants.maxLimitOfTotalFileSent;



  List<XFile>? getXFileFromMediaFileModel(List<MediaFileModel> mediaFileModel) {
    return mediaFileModel
        .map((model) => model.file)
        .whereType<XFile>() // Filters out any null values
        .toList();
  }

  bool isVideoExtension(String path) {
    final fileExtension = path.split('.').last.toLowerCase();

    const videoExtensions = [
      'mp4', 'mkv', 'avi', 'mov', 'flv', 'wmv', 'webm', 'mpeg', 'mpg', '3gp', 'ogv'
    ];
    return videoExtensions.contains(fileExtension);
  }
  Future<String?> generateThumbnail(String filePath) async {
    final directory = await getTemporaryDirectory();

    final thumbnailPath = await VideoThumbnail.thumbnailFile(
      video: filePath, // Replace with your video URL
      thumbnailPath: directory.path,
      imageFormat: ImageFormat.PNG,
      maxHeight: 100,
      maxWidth: 200,
      quality: 1,
    );

    return thumbnailPath.path;
  }



  void showSuffixIcon(BuildContext context,String text){
    if(text.isNotEmpty){
      _isActiveSuffixIcon = true;
    }else if(text.isEmpty){
      _isActiveSuffixIcon = false;
      _isSearchComplete = false;
    }
    notifyListeners();
  }


  bool isSameUserWithPreviousMessage(Message? previousConversation, Message currentConversation){
    if(getSenderType(previousConversation) == getSenderType(currentConversation) && previousConversation?.message != null && currentConversation.message !=null){
      return true;
    }
    return false;
  }
  bool isSameUserWithNextMessage( Message currentConversation, Message? nextConversation){
    if(getSenderType(currentConversation) == getSenderType(nextConversation) && nextConversation?.message != null && currentConversation.message !=null){
      return true;
    }
    return false;
  }


  SenderType getSenderType(Message? senderData) {
    if (senderData?.sentByCustomer ?? false) {
      return SenderType.customer;
    } else if (senderData?.sentBySeller ?? false) {
      return SenderType.seller;
    } else if (senderData?.sentByAdmin ?? false) {
      return SenderType.admin;
    } else if (senderData?.sentByDeliveryman ?? false) {
      return SenderType.deliveryMan;
    } else {
      return SenderType.unknown;
    }
  }



  String getChatTime (String todayChatTimeInUtc , String? nextChatTimeInUtc) {
    String chatTime = '';
    DateTime todayConversationDateTime = DateConverter.isoUtcStringToLocalTimeOnly(todayChatTimeInUtc);
    DateTime nextConversationDateTime;
    DateTime currentDate = DateTime.now();

    if(nextChatTimeInUtc == null){
      String chatTime = DateConverter.isoStringToLocalDateAndTime(todayChatTimeInUtc);
      return chatTime;
    }else{
      nextConversationDateTime = DateConverter.isoUtcStringToLocalTimeOnly(nextChatTimeInUtc);


      if(todayConversationDateTime.difference(nextConversationDateTime) < const Duration(minutes: 30) &&
          todayConversationDateTime.weekday == nextConversationDateTime.weekday){
        chatTime = '';
      }else if(currentDate.weekday != todayConversationDateTime.weekday
          && DateConverter.countDays(todayConversationDateTime) < 6){

        if( (currentDate.weekday -1 == 0 ? 7 : currentDate.weekday -1) == todayConversationDateTime.weekday){
          chatTime = DateConverter.convert24HourTimeTo12HourTimeWithDay(todayConversationDateTime, false);
        }else{
          chatTime = DateConverter.convertStringTimeToDate(todayConversationDateTime);
        }

      }else if(currentDate.weekday == todayConversationDateTime.weekday
          && DateConverter.countDays(todayConversationDateTime) < 6){
        chatTime = DateConverter.convert24HourTimeTo12HourTimeWithDay(todayConversationDateTime, true);
      }else{
        chatTime = DateConverter.isoStringToLocalDateAndTimeConversation(todayChatTimeInUtc);
      }
    }
    return chatTime;
  }

  Future<void> pickOtherFile(bool isRemove, {int? index}) async {
    final existing = pickedFiles;
    if (isRemove) {
      if (existing == null || index == null || index < 0 || index >= existing.length) {
        return;
      }
      existing.removeAt(index);
    } else {
      final allowed = <String>[
        'doc', 'docx', 'txt', 'csv', 'xls', 'xlsx', 'pdf',
        if (!AppConstants.demo) ...['rar', 'tar', 'targz', 'zip'],
      ];
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: allowed,
        allowMultiple: true,
        withReadStream: true,
      );
      if (selection.isEmpty) return;
      final context = Get.context;
      if (context == null || !context.mounted) return;
      pickedFiles = _validatedDocuments(context, selection, allowed);
    }
    final files = pickedFiles ?? <PlatformFile>[];
    _singleFIleCrossMaxLimit = false;
    _pickedFIleCrossMaxLength = files.length > AppConstants.maxLimitOfTotalFileSent;
    _pickedFIleCrossMaxLimit = exceedsDocumentLimit(
        ImageValidationHelper.getMultipleFileSizeFromPlatformFiles(files));
    notifyListeners();
  }

  static bool exceedsDocumentLimit(double sizeInMiB) =>
      !sizeInMiB.isFinite || sizeInMiB > AppConstants.maxLimitOfFileSentINConversation;

  List<PlatformFile> _validatedDocuments(BuildContext context,
      List<PlatformFile> selection, List<String> allowed) {
    final limit = context.read<SplashController>().configModel
        ?.systemGeneralFileUploadMaxSize ?? AppConstants.maxSizeOfASingleFile;
    final valid = <PlatformFile>[];
    var invalidExtension = false;
    var tooLarge = false;
    for (final file in selection) {
      final size = ImageValidationHelper.getFileSizeFromPlatformFileToDouble(file);
      if (!size.isFinite || size > limit) {
        tooLarge = true;
      } else if (!allowed.contains(file.extension?.toLowerCase())) {
        invalidExtension = true;
      } else {
        valid.add(file);
      }
    }
    if (tooLarge) {
      showCustomSnackBarWidget(
          '${getTranslated('maximum_file_size', context)} ${limit}MB',
          context, snackBarType: SnackBarType.warning);
    }
    if (invalidExtension) {
      showCustomSnackBarWidget('${getTranslated('invalid_file_type', context)} ',
          context, snackBarType: SnackBarType.error);
    }
    return valid;
  }

  void downloadFile(String url, String dir, String openFileUrl, String fileName) async {

    var snackBar = const SnackBar(content: Text('Downloading....'),backgroundColor: Colors.black54, duration: Duration(seconds: 1),);
    ScaffoldMessenger.of(Get.context!).showSnackBar(snackBar);

    final task  = await FlutterDownloader.enqueue(
      url: url,
      savedDir: dir,
      fileName: fileName,
      showNotification: true,
      saveInPublicStorage: true,
      openFileFromNotification: true,
    );

    if (kDebugMode) {
      print('Chat attachment or message processed');
    }

    if(task !=null){
      await OpenFile.open(openFileUrl);
    }
  }


  Future<void> multiDownload(List<String> urls, String zipFileName) async {
    _showDownloadSnackBar('Preparing download...', Colors.black54, 1);

    try {
      // Temporary directory for storing files and zip
      final tempDir = await getTemporaryDirectory();
      final zipFilePath = '${tempDir.path}/$zipFileName';

      // Download each file to temp directory
      final downloadedFiles = await _downloadFilesToTemp(urls, tempDir.path);

      // Create ZIP file
      _createZipFile(zipFilePath, downloadedFiles);

      // Notify user about downloading ZIP
      _showDownloadSnackBar('Downloading ZIP file...', Colors.black54, 2);

      // Save ZIP file to specified location
      await _saveAndOpenZip(zipFilePath, zipFileName);
    } catch (e) {
      debugPrint('Error: $e');
      _showDownloadSnackBar('Failed to download files', Colors.red, 2);
    }
  }

  void _showDownloadSnackBar(String message, Color backgroundColor, int seconds) {
    final snackBar = SnackBar(
      content: Text(message),
      backgroundColor: backgroundColor,
      duration: Duration(seconds: seconds),
    );
    ScaffoldMessenger.of(Get.context!).showSnackBar(snackBar);
  }

  Future<List<File>> _downloadFilesToTemp(List<String> urls, String tempDirPath) async {
    List<File> downloadedFiles = [];
    for (var i = 0; i < urls.length; i++) {
      final fileName = 'file_$i'; // Name files uniquely
      final filePath = '$tempDirPath/$fileName';
      await FlutterDownloader.enqueue(
        url: urls[i],
        savedDir: tempDirPath,
        fileName: fileName,
        showNotification: false,
        saveInPublicStorage: false,
      );
      downloadedFiles.add(File(filePath));
    }
    return downloadedFiles;
  }

  void _createZipFile(String zipFilePath, List<File> downloadedFiles) {
    final encoder = ZipFileEncoder();
    encoder.create(zipFilePath);
    for (var file in downloadedFiles) {
      encoder.addFile(file);
    }
    encoder.close();
  }

  Future<void> _saveAndOpenZip(String zipFilePath, String zipFileName) async {
    final dir = await getExternalStorageDirectory(); // Adjust as needed
    final zipSavedPath = '${dir!.path}/$zipFileName';
    final savedZipFile = await File(zipFilePath).copy(zipSavedPath);

    // Open the ZIP file
    await OpenFile.open(savedZipFile.path);
  }


  String getChatTimeWithPrevious (Message currentChat, Message? previousChat) {
    DateTime todayConversationDateTime = DateConverter
        .isoUtcStringToLocalTimeOnly(currentChat.createdAt ?? "");

    DateTime previousConversationDateTime;

    if (previousChat?.createdAt == null) {
      return 'Not-Same';
    } else {
      previousConversationDateTime =
          DateConverter.isoUtcStringToLocalTimeOnly(previousChat!.createdAt!);
      if (kDebugMode) {
        print("The Difference is ${previousConversationDateTime.difference(todayConversationDateTime) < const Duration(minutes: 30)}");
      }
      if (previousConversationDateTime.difference(todayConversationDateTime) <
          const Duration(minutes: 30) &&
          todayConversationDateTime.weekday ==
              previousConversationDateTime.weekday && isSameUserWithPreviousMessage(currentChat, previousChat)) {
        return '';
      } else {
        return 'Not-Same';
      }
    }

  }


  void toggleOnClickMessage ({required String onMessageTimeShowID}) {
    _onImageOrFileTimeShowID = '';
    _isClickedOnImageOrFile = false;
    if(_isClickedOnMessage && _onMessageTimeShowID != onMessageTimeShowID){
      _onMessageTimeShowID = onMessageTimeShowID;
    }else if(_isClickedOnMessage && _onMessageTimeShowID == onMessageTimeShowID){
      _isClickedOnMessage = false;
      _onMessageTimeShowID = '';
    }else{
      _isClickedOnMessage = true;
      _onMessageTimeShowID = onMessageTimeShowID;
    }
    notifyListeners();
  }


  String? getOnPressChatTime(Message currentConversation){
    if(currentConversation.id.toString() == _onMessageTimeShowID || currentConversation.id.toString() == _onImageOrFileTimeShowID){
      DateTime currentDate = DateTime.now();
      DateTime todayConversationDateTime = DateConverter.isoUtcStringToLocalTimeOnly(
          currentConversation.createdAt ?? ""
      );

      if(currentDate.weekday != todayConversationDateTime.weekday && DateConverter.countDays(todayConversationDateTime) <= 7){
        return DateConverter.convertStringTimeToDateChatting(todayConversationDateTime);

      }else if(currentDate.weekday == todayConversationDateTime.weekday && DateConverter.countDays(todayConversationDateTime) <= 7){
        return  DateConverter.convert24HourTimeTo12HourTime(todayConversationDateTime);

      }else{
        return DateConverter.isoStringToLocalDateAndTime(currentConversation.createdAt!);
      }
    }else{
      return null;
    }
  }


  void resetIsSearchComplete({bool isUpdate = true}){
    _isSearchComplete = false;

    if(isUpdate) {
      notifyListeners();
    }
  }

}

