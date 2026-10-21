import 'package:case_data/data/dto/case_response.dart';
import 'package:case_data/data/mapper/case_summary_mapper.dart';
import 'package:case_data/data/mapper/submission_track_mapper.dart';
import 'package:case_data/domain/entities/case.dart';
import 'package:case_data/domain/entities/last_turn.dart';

/// `CaseResponse` → [Case].
extension CaseMapper on CaseResponse {
  Case toEntity() => Case(
    id: id,
    title: title,
    status: status,
    planStatus: planStatus,
    createdAt: createdAt,
    updatedAt: updatedAt,
    facts: facts,
    activeTurnId: activeTurnId,
    nextAction: nextAction?.toEntity(),
    lastTurn: switch (lastTurn) {
      final turn? => LastTurn(turnId: turn.turnId, status: turn.status),
      null => null,
    },
    submissionTracks: [for (final track in submissionTracks) track.toEntity()],
  );
}
