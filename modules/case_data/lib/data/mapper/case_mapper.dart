import 'package:case_data/data/dto/case_response.dart';
import 'package:case_data/data/mapper/case_summary_mapper.dart';
import 'package:case_data/data/mapper/submission_track_mapper.dart';
import 'package:case_data/domain/entities/case.dart';
import 'package:case_data/domain/entities/case_digest.dart';
import 'package:case_data/domain/entities/last_turn.dart';
import 'package:case_data/domain/entities/raw_facts.dart';

/// `CaseResponse` → [Case].
extension CaseMapper on CaseResponse {
  Case toEntity() => Case(
    id: id,
    title: title,
    customTitle: customTitle,
    status: status,
    archivedAt: archivedAt,
    planStatus: planStatus,
    createdAt: createdAt,
    updatedAt: updatedAt,
    facts: facts,
    rawFacts: RawFacts(rawFacts),
    activeTurnId: activeTurnId,
    nextAction: nextAction?.toEntity(),
    digest: digest?.toEntity() ?? CaseDigest.empty,
    lastTurn: switch (lastTurn) {
      final turn? => LastTurn(turnId: turn.turnId, status: turn.status),
      null => null,
    },
    submissionTracks: [for (final track in submissionTracks) track.toEntity()],
  );
}
