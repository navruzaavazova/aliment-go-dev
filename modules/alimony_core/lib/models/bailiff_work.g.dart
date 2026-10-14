// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bailiff_work.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BailiffWork _$BailiffWorkFromJson(Map<String, dynamic> json) => BailiffWork(
  documentsOnHand: (json['documents_on_hand'] as List<dynamic>?)
      ?.map(
        (e) => $enumDecode(
          _$DocumentOnHandEnumMap,
          e,
          unknownValue: DocumentOnHand.unknown,
        ),
      )
      .toList(),
);

Map<String, dynamic> _$BailiffWorkToJson(BailiffWork instance) =>
    <String, dynamic>{
      'documents_on_hand': instance.documentsOnHand
          ?.map((e) => _$DocumentOnHandEnumMap[e]!)
          .toList(),
    };

const _$DocumentOnHandEnumMap = {
  DocumentOnHand.openingOrder: 'opening_order',
  DocumentOnHand.debtCalc: 'debt_calc',
  DocumentOnHand.refusals: 'refusals',
  DocumentOnHand.complaintsAndReplies: 'complaints_and_replies',
  DocumentOnHand.other: 'other',
  DocumentOnHand.unknown: 'unknown',
};
