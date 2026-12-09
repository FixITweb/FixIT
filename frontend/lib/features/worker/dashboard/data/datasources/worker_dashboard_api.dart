import '../models/worker_dashboard_model.dart';
import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/endpoints.dart';

class WorkerDashboardApi {
  final ApiClient apiClient;

  WorkerDashboardApi(this.apiClient);

  Future<WorkerDashboardModel> getWorkerDashboard() async {
    final response = await apiClient.get(
      Endpoints.workerDashboard,
      requireAuth: true,
    );
    return WorkerDashboardModel.fromJson(response.data);
  }
}
