sealed class HomeEvent {
  const HomeEvent();
}

final class FetchHomeDataEvent extends HomeEvent {
  const FetchHomeDataEvent({this.id = '1'});

  final String id;
}
