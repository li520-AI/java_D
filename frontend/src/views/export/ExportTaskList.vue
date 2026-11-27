<!--
  导出任务（成员D）
  后端：ExportTaskController（/api/v1/export-tasks）
  - 用户导出 / 操作日志导出走异步任务，避免长请求
  - 列表只显示自己的任务（超管可看全部，本页固定 onlyMine=true）
  - 任务状态由后台线程推进，本页每 4 秒刷新一次列表
-->
<template>
  <div class="export-task">
    <div class="page-header">
      <div class="page-header__left">
        <h1 class="page-header__title">导出任务</h1>
        <p class="page-header__desc">
          大数据量导出走后台任务中心：提交后立即返回任务号，生成完成后再下载 CSV。
        </p>
      </div>
      <div class="page-header__actions">
        <el-button :loading="loading" @click="refreshAll">
          <el-icon><Refresh /></el-icon>
          <span>刷新</span>
        </el-button>
        <el-button v-if="canCleanup" plain @click="onCleanup">
          <el-icon><Delete /></el-icon>
          <span>清理过期文件</span>
        </el-button>
        <el-button type="primary" @click="openCreate">
          <el-icon><Download /></el-icon>
          <span>新建导出</span>
        </el-button>
      </div>
    </div>

    <div class="stat-grid">
      <StatCard label="任务总数" :value="summary.total" hint="我的导出任务" tone="primary" :icon="Files" />
      <StatCard label="排队 / 执行中" :value="summary.running" hint="后台线程正在处理" tone="warning" :icon="Clock" />
      <StatCard label="成功" :value="summary.success" hint="文件已生成，可下载" tone="success" :icon="CircleCheck" />
      <StatCard label="失败 / 过期" :value="summary.failed" hint="失败原因在详情里" tone="danger" :icon="CircleClose" />
    </div>

    <div class="app-card">
      <el-alert
        type="info"
        :closable="false"
        show-icon
        title="导出文件默认保留 24 小时，过期后由清理任务删除。"
        description="CSV 带 UTF-8 BOM，可直接用 Excel 打开；操作日志导出受 log:view 数据权限约束。"
        class="export-tip"
      />

      <PageTable
        ref="tableRef"
        :columns="columns"
        :request="request"
        :request-config="{ showLoading: false }"
        show-index
      >
        <template #toolbar>
          <span class="toolbar-hint">
            <el-icon><InfoFilled /></el-icon>
            只显示当前账号发起的任务
          </span>
        </template>

        <template #col-status="{ row }">
          <el-tag :type="statusMeta(row.status).type" effect="light" round size="small">
            {{ row.statusDesc || statusMeta(row.status).label }}
          </el-tag>
        </template>

        <template #col-progress="{ row }">
          <el-progress
            :percentage="row.progress || 0"
            :status="progressStatus(row.status)"
            :stroke-width="8"
            :show-text="row.status === 1 || row.status === 0"
          />
        </template>

        <template #col-createTime="{ row }">
          <span class="mono-text">{{ formatDateTime(row.createTime) }}</span>
        </template>

        <template #col-actions="{ row }">
          <div class="row-actions">
            <el-button
              v-if="row.downloadable"
              link
              type="primary"
              size="small"
              @click="onDownload(row)"
            >
              下载
            </el-button>
            <el-button link type="primary" size="small" @click="openDetail(row)">详情</el-button>
            <el-button link type="danger" size="small" @click="onDelete(row)">删除</el-button>
          </div>
        </template>

        <template #empty>
          <el-empty description="还没有导出任务，点击右上角新建" :image-size="110" />
        </template>
      </PageTable>
    </div>

    <!-- 新建导出 -->
    <el-dialog v-model="createVisible" title="新建导出任务" width="620px" :close-on-click-modal="false">
      <el-form label-position="top">
        <el-form-item label="导出类型">
          <el-radio-group v-model="form.taskType">
            <el-radio-button :value="1">用户导出</el-radio-button>
            <el-radio-button :value="2">操作日志导出</el-radio-button>
          </el-radio-group>
        </el-form-item>
        <el-form-item label="任务名称（可选）">
          <el-input v-model="form.taskName" maxlength="100" placeholder="留空则自动生成" />
        </el-form-item>

        <template v-if="form.taskType === 1">
          <div class="form-grid">
            <el-form-item label="用户名">
              <el-input v-model="form.username" clearable placeholder="精确/模糊由后端决定" />
            </el-form-item>
            <el-form-item label="昵称">
              <el-input v-model="form.nickname" clearable placeholder="昵称关键字" />
            </el-form-item>
            <el-form-item label="手机号">
              <el-input v-model="form.phone" clearable placeholder="手机号" />
            </el-form-item>
            <el-form-item label="状态">
              <el-select v-model="form.status" clearable placeholder="全部">
                <el-option label="正常" :value="1" />
                <el-option label="禁用" :value="0" />
              </el-select>
            </el-form-item>
          </div>
        </template>

        <template v-else>
          <div class="form-grid">
            <el-form-item label="模块">
              <el-input v-model="form.module" clearable placeholder="如 文章管理" />
            </el-form-item>
            <el-form-item label="操作人">
              <el-input v-model="form.operName" clearable placeholder="账号" />
            </el-form-item>
          </div>
          <el-form-item label="操作时间">
            <el-date-picker
              v-model="form.logDateRange"
              type="daterange"
              unlink-panels
              range-separator="至"
              start-placeholder="开始日期"
              end-placeholder="结束日期"
              value-format="YYYY-MM-DD"
              style="width: 100%"
            />
          </el-form-item>
        </template>
      </el-form>

      <el-alert
        type="warning"
        :closable="false"
        show-icon
        title="导出权限由后端按类型校验：用户导出需要 system:user:export，日志导出需要 system:log:list。"
      />

      <template #footer>
        <el-button @click="createVisible = false">取消</el-button>
        <el-button type="primary" :loading="submitting" @click="onSubmit">提交任务</el-button>
      </template>
    </el-dialog>

    <!-- 详情 -->
    <el-drawer v-model="detailVisible" title="导出任务详情" size="480px" append-to-body>
      <template v-if="current">
        <el-descriptions :column="1" border size="small">
          <el-descriptions-item label="任务号">
            <span class="mono-text">{{ current.taskNo }}</span>
          </el-descriptions-item>
          <el-descriptions-item label="任务名称">{{ current.taskName }}</el-descriptions-item>
          <el-descriptions-item label="类型">{{ current.taskTypeDesc }}</el-descriptions-item>
          <el-descriptions-item label="状态">
            <el-tag :type="statusMeta(current.status).type" effect="light" round size="small">
              {{ current.statusDesc || statusMeta(current.status).label }}
            </el-tag>
          </el-descriptions-item>
          <el-descriptions-item label="进度">{{ current.progress ?? 0 }}%</el-descriptions-item>
          <el-descriptions-item label="总行数">{{ current.totalRows ?? '—' }}</el-descriptions-item>
          <el-descriptions-item label="文件大小">{{ formatFileSize(current.fileSize) }}</el-descriptions-item>
          <el-descriptions-item label="发起人">{{ current.requesterName || '—' }}</el-descriptions-item>
          <el-descriptions-item label="创建时间">{{ formatDateTime(current.createTime) }}</el-descriptions-item>
          <el-descriptions-item label="结束时间">{{ formatDateTime(current.endTime) }}</el-descriptions-item>
          <el-descriptions-item label="过期时间">{{ formatDateTime(current.expireTime) }}</el-descriptions-item>
          <el-descriptions-item v-if="current.errorMsg" label="失败原因">
            <span class="danger-text">{{ current.errorMsg }}</span>
          </el-descriptions-item>
        </el-descriptions>
        <el-button
          v-if="current.downloadable"
          type="primary"
          class="detail-download"
          @click="onDownload(current)"
        >
          下载文件
        </el-button>
      </template>
    </el-drawer>
  </div>
</template>

<script setup>
import { computed, onBeforeUnmount, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import 'element-plus/es/components/message/style/css'
import 'element-plus/es/components/message-box/style/css'
import {
  CircleCheck,
  CircleClose,
  Clock,
  Delete,
  Download,
  Files,
  InfoFilled,
  Refresh
} from '@element-plus/icons-vue'
import PageTable from '@/components/PageTable.vue'
import StatCard from '@/components/StatCard.vue'
import { useUserStore } from '@/store/user'
import {
  cleanupExportTasks,
  deleteExportTask,
  exportDownloadUrl,
  pageExportTasks,
  submitExportTask
} from '@/api/modules/export'
import { EXPORT_STATUS_MAP, metaOf } from '@/utils/dict'
import { formatDateTime, formatFileSize } from '@/utils/format'

defineOptions({ name: 'ExportTaskList' })

const userStore = useUserStore()
const canCleanup = userStore.hasPermission('system:export:manage')

const tableRef = ref(null)
const loading = ref(false)
const createVisible = ref(false)
const submitting = ref(false)
const detailVisible = ref(false)
const current = ref(null)

const columns = [
  { prop: 'taskNo', label: '任务号', width: 170 },
  { prop: 'taskTypeDesc', label: '类型', width: 100 },
  { prop: 'taskName', label: '任务名称', minWidth: 150 },
  { prop: 'status', label: '状态', width: 90, align: 'center' },
  { prop: 'progress', label: '进度', minWidth: 130 },
  { prop: 'totalRows', label: '行数', width: 70, align: 'right' },
  { prop: 'createTime', label: '创建时间', width: 140 },
  { prop: 'actions', label: '操作', width: 150, align: 'center', fixed: 'right', overflowTip: false }
]

function request(params, config) {
  return pageExportTasks({ ...params, onlyMine: true }, config)
}

const summary = reactive({ total: 0, running: 0, success: 0, failed: 0 })

async function loadSummary() {
  try {
    const data = await pageExportTasks({ page: 1, size: 100, onlyMine: true }, { showLoading: false })
    const rows = data?.records || []
    summary.total = Number(data?.total ?? rows.length)
    summary.running = rows.filter((r) => r.status === 0 || r.status === 1).length
    summary.success = rows.filter((r) => r.status === 2).length
    summary.failed = rows.filter((r) => r.status === 3 || r.status === 4).length
  } catch (e) {
    // 错误提示由 request 拦截器统一处理
  }
}

function statusMeta(code) {
  return metaOf(EXPORT_STATUS_MAP, code)
}

function progressStatus(code) {
  if (code === 2) return 'success'
  if (code === 3) return 'exception'
  return ''
}

function refreshAll() {
  tableRef.value?.refresh()
  loadSummary()
}

const form = reactive({
  taskType: 2,
  taskName: '',
  username: '',
  nickname: '',
  phone: '',
  status: null,
  module: '',
  operName: '',
  logDateRange: []
})

function openCreate() {
  form.taskType = 2
  form.taskName = ''
  form.username = ''
  form.nickname = ''
  form.phone = ''
  form.status = null
  form.module = ''
  form.operName = ''
  form.logDateRange = []
  createVisible.value = true
}

function buildParams() {
  const params = {}
  if (form.taskType === 1) {
    if (form.username) params.username = form.username
    if (form.nickname) params.nickname = form.nickname
    if (form.phone) params.phone = form.phone
    if (form.status !== null && form.status !== '') params.status = String(form.status)
  } else {
    if (form.module) params.module = form.module
    if (form.operName) params.operName = form.operName
    if (form.logDateRange?.length === 2) {
      params.beginTime = `${form.logDateRange[0]} 00:00:00`
      params.endTime = `${form.logDateRange[1]} 23:59:59`
    }
  }
  return params
}

async function onSubmit() {
  submitting.value = true
  try {
    const taskNo = await submitExportTask({
      taskType: form.taskType,
      taskName: form.taskName || undefined,
      params: buildParams()
    })
    ElMessage.success(`任务已提交：${taskNo}`)
    createVisible.value = false
    refreshAll()
  } catch (e) {
    // 错误提示由 request 拦截器统一处理
  } finally {
    submitting.value = false
  }
}

function onDownload(row) {
  if (!row?.downloadable) return
  window.open(exportDownloadUrl(row.id), '_blank')
}

function openDetail(row) {
  current.value = row
  detailVisible.value = true
}

async function onDelete(row) {
  try {
    await ElMessageBox.confirm(
      `确定删除导出任务“${row.taskName}”吗？文件会一并删除。`,
      '删除导出任务',
      { type: 'warning', confirmButtonText: '删除', cancelButtonText: '取消' }
    )
    await deleteExportTask(row.id)
    ElMessage.success('已删除')
    refreshAll()
  } catch (e) {
    // 取消或接口错误：接口错误已由 request 拦截器提示
  }
}

async function onCleanup() {
  try {
    const count = await cleanupExportTasks()
    ElMessage.success(`本次清理 ${count ?? 0} 项`)
    refreshAll()
  } catch (e) {
    // 错误提示由 request 拦截器统一处理
  }
}

let timer = null

onMounted(() => {
  loadSummary()
  timer = window.setInterval(() => {
    tableRef.value?.refresh()
    loadSummary()
  }, 4000)
})

onBeforeUnmount(() => {
  if (timer) window.clearInterval(timer)
})
</script>

<style scoped>
.stat-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 14px;
  margin-bottom: 16px;
}

.export-tip {
  margin-bottom: 16px;
}

.toolbar-hint {
  display: inline-flex;
  gap: 4px;
  align-items: center;
  font-size: 12px;
  color: var(--app-text-3);
}

.row-actions {
  display: flex;
  gap: 2px;
  justify-content: center;
}

.mono-text {
  font-family: 'JetBrains Mono', Consolas, 'Courier New', monospace;
  font-size: 12.5px;
}

.form-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 0 14px;
}

.detail-download {
  width: 100%;
  margin-top: 16px;
}

.danger-text {
  color: var(--app-danger);
  word-break: break-all;
}

@media (max-width: 1200px) {
  .stat-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}

@media (max-width: 720px) {
  .stat-grid,
  .form-grid {
    grid-template-columns: 1fr;
  }
}
</style>
