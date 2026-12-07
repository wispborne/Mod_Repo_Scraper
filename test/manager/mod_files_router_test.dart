import 'package:mod_repo_scraper/manager/cancel_token.dart';
import 'package:mod_repo_scraper/manager/job.dart';
import 'package:mod_repo_scraper/manager/modrepo_service.dart';
import 'package:mod_repo_scraper/manager/run_reporter.dart';
import 'package:mod_repo_scraper/manager/scraper_service.dart';
import 'package:test/test.dart';

import 'fake_job_runner.dart';

/// A mod file read that says how many files it tried.
class FakeModFiles implements JobRunner {
  final List<JobRequest> ran = [];
  int checked = 2;
  bool stop = false;

  @override
  Future<JobOutcome> runJob(JobRequest request,
      {RunReporter reporter = const SilentRunReporter(), CancelToken? cancel, String? runId}) async {
    ran.add(request);
    if (stop) cancel?.cancel();
    return JobOutcome(
      itemsDone: 1,
      itemsTotal: 1,
      cancelled: stop,
      files: (checked: checked, partial: checked, whole: 0, bytes: 100, failed: 0),
    );
  }
}

void main() {
  late FakeJobRunner qb, modRepo, publish;
  late FakeModFiles modFiles;
  late JobRouter router;
  setUp(() {
    qb = FakeJobRunner();
    modRepo = FakeJobRunner();
    publish = FakeJobRunner();
    modFiles = FakeModFiles();
    router = JobRouter(qb: qb, modRepo: modRepo, publish: publish, modFiles: modFiles);
  });

  test('a read is followed by a rebuild and, when asked, a publish', () async {
    final outcome =
        await router.runJob(const JobRequest(kind: JobKind.readModFiles, publishAfter: true), cancel: CancelToken());
    expect(modFiles.ran.single.kind, JobKind.readModFiles);
    expect(qb.ran.single.kind, JobKind.rebuildBundle);
    expect(publish.ran.single.kind, JobKind.publishOutputs);
    expect(outcome.files?.checked, 2);
  });

  test('a read that tried nothing rebuilds nothing', () async {
    modFiles.checked = 0;
    await router.runJob(const JobRequest(kind: JobKind.readModFiles), cancel: CancelToken());
    expect(qb.ran, isEmpty);
  });

  test('a stopped read rebuilds nothing', () async {
    modFiles.stop = true;
    await router.runJob(const JobRequest(kind: JobKind.readModFiles, publishAfter: true), cancel: CancelToken());
    expect(qb.ran, isEmpty);
    expect(publish.ran, isEmpty);
  });

  test('Fetch and update reads mod files after its rebuild and before publishing', () async {
    await router.runJob(
        const JobRequest(kind: JobKind.fetchAndUpdate, readModFiles: true, publishAfter: true),
        cancel: CancelToken());
    expect(modFiles.ran.single.modFileScope, ModFileScope.changed);
    expect([for (final r in qb.ran) r.kind], [JobKind.fullRun, JobKind.rebuildBundle]);
    expect(publish.ran, hasLength(1));
  });

  test('Fetch and update without the box reads no mod file', () async {
    await router.runJob(const JobRequest(kind: JobKind.fetchAndUpdate), cancel: CancelToken());
    expect(modFiles.ran, isEmpty);
  });
}
