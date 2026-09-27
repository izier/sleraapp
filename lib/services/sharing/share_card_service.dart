import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/cloud_functions_config.dart';

class ShareCardService {
  const ShareCardService();

  static String buildShareUrl({required String id, String type = 'recipe'}) {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return '';
    final endpoint = CloudFunctionsConfig.endpoint('rendersharecard');
    return '$endpoint?id=${Uri.encodeComponent(cleanId)}&type=${Uri.encodeComponent(type)}';
  }

  static Future<void> shareRecipe(
    BuildContext context, {
    required String recipeId,
    required String recipeTitle,
  }) async {
    final shareUrl = buildShareUrl(id: recipeId, type: 'recipe');
    final message = 'Check out "$recipeTitle" on Slera!\n$shareUrl';
    final box = context.findRenderObject() as RenderBox?;
    final sharePositionOrigin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : null;

    await SharePlus.instance.share(
      ShareParams(
        text: message,
        subject: recipeTitle,
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  static Future<void> shareBite(
    BuildContext context, {
    required String biteId,
    required String caption,
  }) async {
    final shareUrl = buildShareUrl(id: biteId, type: 'bite');
    final message = 'Watch this Bite on Slera: "$caption"\n$shareUrl';
    final box = context.findRenderObject() as RenderBox?;
    final sharePositionOrigin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : null;

    await SharePlus.instance.share(
      ShareParams(
        text: message,
        subject: caption,
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  static Future<void> shareStoryImage(
    BuildContext context, {
    required Uint8List imageBytes,
    required String title,
    String? caption,
  }) async {
    final box = context.findRenderObject() as RenderBox?;
    final sharePositionOrigin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : null;

    final tempDir = await getTemporaryDirectory();
    final fileName = 'slera_story_${DateTime.now().millisecondsSinceEpoch}.png';
    final file = File('${tempDir.path}/$fileName');
    await file.writeAsBytes(imageBytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: caption ?? title,
        subject: title,
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  static Future<void> shareHouseholdInvite(
    BuildContext context, {
    required String householdId,
    required String householdName,
  }) async {
    final message =
        'Join my kitchen household "$householdName" on Slera!\n'
        'Household Code: $householdId\n'
        'https://slera.app/household/join?id=$householdId';
    final box = context.findRenderObject() as RenderBox?;
    final sharePositionOrigin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : null;

    await SharePlus.instance.share(
      ShareParams(
        text: message,
        subject: 'Join $householdName on Slera',
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }
}
