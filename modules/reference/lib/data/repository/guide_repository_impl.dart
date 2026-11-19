import 'package:reference/data/data_source/guide_local_data_source.dart';
import 'package:reference/data/data_source/guide_remote_data_source.dart';
import 'package:reference/domain/entities/guide_file.dart';
import 'package:reference/domain/repository_interfaces/guide_repository.dart';

class GuideRepositoryImpl implements GuideRepository {
  const GuideRepositoryImpl({
    required this._remoteDataSource,
    required this._localDataSource,
  });

  final GuideRemoteDataSource _remoteDataSource;
  final GuideLocalDataSource _localDataSource;

  @override
  Future<GuideFile?> local(String guideId) => _localDataSource.read(guideId);

  @override
  Future<GuideFile> download(String guideId) async {
    final bytes = await _remoteDataSource.download(guideId);

    return _localDataSource.write(guideId, bytes);
  }
}
