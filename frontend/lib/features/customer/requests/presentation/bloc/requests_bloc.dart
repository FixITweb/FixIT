import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:frontend/core/error/exceptions.dart';
import 'requests_event.dart';
import 'requests_state.dart';
import '../../../create_request/data/datasources/job_request_api.dart';
import '../../../create_request/data/repositories/job_request_repository.dart';
import '../../../../../core/network/api_client.dart';

class RequestsBloc extends Bloc<RequestsEvent, RequestsState> {
  final JobRequestRepository _repository;

  RequestsBloc()
      : _repository = JobRequestRepository(JobRequestApi(ApiClient())),
        super(RequestsInitial()) {
    on<LoadRequests>((event, emit) async {
      emit(RequestsLoading());
      try {
        final requests = await _repository.getJobRequests();
        emit(RequestsLoaded(requests));
      } catch (e) {
        emit(RequestsError(userMessage(e)));
      }
    });
    on<DeleteRequest>((event, emit) async {
      final current = state;
      if (current is! RequestsLoaded) return;
      // Remove it right away; put it back if the server says no.
      emit(RequestsLoaded(current.requests
          .where((r) => (r as Map<String, dynamic>)['id'] != event.id)
          .toList()));
      try {
        await _repository.deleteJobRequest(event.id);
      } catch (e) {
        emit(current);
      }
    });
  }
}
