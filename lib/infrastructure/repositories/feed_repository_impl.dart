import '../data_sources/remote/firebase/feed_remote_ds.dart';

class FeedRepositoryImpl {
  FeedRepositoryImpl(this.remote);
  final FeedRemoteDataSource remote;

  Future<List<Map<String, dynamic>>> getFeed() async {
    return remote.getFeed();
  }
}
