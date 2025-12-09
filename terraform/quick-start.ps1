# Terraform 快速开始脚本
# 用于快速验证配置和初始化

Write-Host "==================================" -ForegroundColor Cyan
Write-Host "Terraform 华为云 CCE 集群快速开始" -ForegroundColor Cyan
Write-Host "==================================" -ForegroundColor Cyan
Write-Host ""

# 检查 Terraform 是否安装
Write-Host "[1/5] 检查 Terraform..." -ForegroundColor Yellow
if (Get-Command terraform -ErrorAction SilentlyContinue) {
    $tfVersion = terraform version
    Write-Host "✓ Terraform 已安装" -ForegroundColor Green
    Write-Host "  $tfVersion" -ForegroundColor Gray
} else {
    Write-Host "✗ Terraform 未安装！" -ForegroundColor Red
    Write-Host "  请访问 https://www.terraform.io/downloads 下载安装" -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# 检查配置文件
Write-Host "[2/5] 检查配置文件..." -ForegroundColor Yellow
if (Test-Path "terraform.tfvars") {
    Write-Host "✓ terraform.tfvars 已存在" -ForegroundColor Green
} else {
    Write-Host "✗ terraform.tfvars 不存在！" -ForegroundColor Red
    Write-Host "  请复制 terraform.tfvars.example 并填入您的华为云 AK/SK" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  操作步骤：" -ForegroundColor Cyan
    Write-Host "  1. Copy-Item terraform.tfvars.example terraform.tfvars" -ForegroundColor Gray
    Write-Host "  2. notepad terraform.tfvars" -ForegroundColor Gray
    Write-Host "  3. 填入您的 access_key 和 secret_key" -ForegroundColor Gray
    exit 1
}

Write-Host ""

# 初始化 Terraform
Write-Host "[3/5] 初始化 Terraform..." -ForegroundColor Yellow
terraform init
if ($LASTEXITCODE -ne 0) {
    Write-Host "✗ 初始化失败！" -ForegroundColor Red
    exit 1
}
Write-Host "✓ 初始化成功" -ForegroundColor Green

Write-Host ""

# 验证配置
Write-Host "[4/5] 验证配置..." -ForegroundColor Yellow
terraform validate
if ($LASTEXITCODE -ne 0) {
    Write-Host "✗ 配置验证失败！" -ForegroundColor Red
    exit 1
}
Write-Host "✓ 配置验证通过" -ForegroundColor Green

Write-Host ""

# 格式化代码
Write-Host "[5/5] 格式化代码..." -ForegroundColor Yellow
terraform fmt
Write-Host "✓ 代码格式化完成" -ForegroundColor Green

Write-Host ""
Write-Host "=================================="" -ForegroundColor Cyan
Write-Host "准备完成！" -ForegroundColor Green
Write-Host "=================================="" -ForegroundColor Cyan
Write-Host ""
Write-Host "下一步操作：" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. 查看执行计划：" -ForegroundColor Yellow
Write-Host "   terraform plan" -ForegroundColor Gray
Write-Host ""
Write-Host "2. 创建资源：" -ForegroundColor Yellow
Write-Host "   terraform apply" -ForegroundColor Gray
Write-Host ""
Write-Host "3. 查看输出：" -ForegroundColor Yellow
Write-Host "   terraform output" -ForegroundColor Gray
Write-Host ""
Write-Host "4. 销毁资源（完成测试后）：" -ForegroundColor Yellow
Write-Host "   terraform destroy" -ForegroundColor Gray
Write-Host ""
