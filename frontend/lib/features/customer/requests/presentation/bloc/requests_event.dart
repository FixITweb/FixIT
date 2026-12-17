abstract class RequestsEvent {}

class LoadRequests extends RequestsEvent {}

class DeleteRequest extends RequestsEvent {
  final int id;
  DeleteRequest(this.id);
}
