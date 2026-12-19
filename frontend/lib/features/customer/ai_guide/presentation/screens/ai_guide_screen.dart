import 'package:flutter/material.dart';
import 'package:frontend/core/error/exceptions.dart';
import '../../../../../core/network/api_client.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../shared/widgets/fixit_ui.dart';
import '../../../home/presentation/widgets/bottom_nav.dart';

/// Step-by-step DIY repair guide from the AI, shown as a checklist the user
/// ticks off as they go (same flow as the web app's Guide page).
class AIGuideScreen extends StatefulWidget {
  const AIGuideScreen({super.key});

  @override
  State<AIGuideScreen> createState() => _AIGuideScreenState();
}

class _AIGuideScreenState extends State<AIGuideScreen> {
  static const _maxLength = 1000; // the server rejects longer prompts
  static const _examples = [
    'Leaking kitchen tap',
    'Phone not charging',
    'Light switch sparks',
    'Door hinge squeaks',
  ];

  final TextEditingController _promptController = TextEditingController();
  final ApiClient _apiClient = ApiClient();

  bool _isLoading = false;
  String? _error;
  String _askedFor = '';
  List<Map<String, String>>? _steps;
  final Set<int> _done = {};

  Future<void> _getAIGuide() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _error = null;
      _steps = null;
      _done.clear();
    });

    try {
      final response = await _apiClient.post('ai-guide/', data: {'user_prompt': prompt});
      final data = response.data;
      final guide = data is Map ? data['guide'] : null;
      if (guide is! List || guide.isEmpty) {
        throw Exception('empty guide');
      }
      final steps = [
        for (final s in guide)
          if (s is Map)
            {
              'title': (s['title'] ?? 'Step').toString(),
              'description': (s['description'] ?? '').toString(),
            },
      ];
      if (!mounted) return;
      setState(() {
        _steps = steps;
        _askedFor = prompt;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e is Exception && e.toString().contains('empty guide')
          ? "The guide came back empty. Try describing the problem differently."
          : userMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final steps = _steps;

    return Scaffold(
      appBar: AppBar(title: const Text('AI Guide')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          FadeSlideIn(
            child: HeroPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2DD4BF).withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFF5EEAD4)),
                  ),
                  const SizedBox(height: 14),
                  Text('Fix small things yourself',
                      style: AppTheme.brandHeaderTitleStyle.copyWith(fontSize: 22)),
                  const SizedBox(height: 6),
                  Text(
                    'Describe the problem and get a safe, step-by-step guide. If it looks risky, book a technician instead.',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.75), height: 1.4),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(
            index: 1,
            child: SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _promptController,
                    maxLength: _maxLength,
                    minLines: 2,
                    maxLines: 4,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _isLoading ? null : _getAIGuide(),
                    decoration: const InputDecoration(
                      hintText: 'e.g. My bathroom sink drains very slowly',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final ex in _examples)
                        ActionChip(
                          label: Text(ex),
                          avatar: Icon(Icons.bolt_rounded, size: 16, color: scheme.primary),
                          onPressed: _isLoading
                              ? null
                              : () {
                                  _promptController.text = ex;
                                  _getAIGuide();
                                },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _isLoading ? null : _getAIGuide,
                    icon: _isLoading
                        ? SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(color: scheme.onPrimary, strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_rounded, size: 20),
                    label: Text(_isLoading ? 'Writing your guide…' : 'Get AI Fix Guide'),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: scheme.error),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_error!, style: const TextStyle(fontWeight: FontWeight.w600))),
                ],
              ),
            ),
          ],
          if (steps != null) ...[
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text('Guide: $_askedFor',
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge),
                ),
                const SizedBox(width: 8),
                Text('${_done.length}/${steps.length} done',
                    style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: steps.isEmpty ? 0 : _done.length / steps.length),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => LinearProgressIndicator(value: v, minHeight: 8),
              ),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < steps.length; i++)
              FadeSlideIn(
                index: i,
                child: _StepCard(
                  number: i + 1,
                  title: steps[i]['title']!,
                  description: steps[i]['description']!,
                  done: _done.contains(i),
                  onToggle: () => setState(() => _done.contains(i) ? _done.remove(i) : _done.add(i)),
                ),
              ),
            if (_done.length == steps.length && steps.isNotEmpty)
              FadeSlideIn(
                child: Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: FixColors.completed.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.celebration_rounded, color: FixColors.completed),
                      SizedBox(width: 10),
                      Expanded(child: Text('All done! Nice work.', style: TextStyle(fontWeight: FontWeight.w700))),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.pushReplacementNamed(context, '/customer-home'),
              icon: const Icon(Icons.handyman_outlined),
              label: const Text('Rather have a pro do it? Find a technician'),
            ),
          ],
        ],
      ),
      bottomNavigationBar: const BottomNav(currentIndex: 2),
    );
  }
}

class _StepCard extends StatelessWidget {
  final int number;
  final String title;
  final String description;
  final bool done;
  final VoidCallback onToggle;
  const _StepCard({
    required this.number,
    required this.title,
    required this.description,
    required this.done,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: done ? 0.65 : 1,
        child: SectionCard(
          padding: EdgeInsets.zero,
          child: PressableScale(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? scheme.primary : scheme.secondaryContainer,
                    ),
                    child: done
                        ? Icon(Icons.check_rounded, size: 18, color: scheme.onPrimary)
                        : Text('$number', style: TextStyle(fontWeight: FontWeight.w800, color: scheme.primary)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                decoration: done ? TextDecoration.lineThrough : null,
                              ),
                        ),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(description, style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
