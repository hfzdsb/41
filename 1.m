%% 完整MATLAB交互测度代码（读取同文件夹下 1.xlsx）
% 数据结构要求（必须严格满足）：
%   1.xlsx 为纯数值Excel文件（无表头、无文字）
%   前 (N) 行   → 每行是一个特征，列为样本（共 Q 个样本）
%   最后 1 行   → 输出值 Y（与样本一一对应）
% 输出：
%   mu          → 每个非空特征子集的交互测度（关联度）
%   subset_map  → 每个子集对应的特征索引
%   e           → 常数项

clear; clc; close all;

%% 1. 读取同文件夹下的 1.xlsx
filename = '1.xlsx';                % 文件名（放在当前MATLAB工作目录）
if ~exist(filename, 'file')
    error('未找到文件 %s，请确保它在当前文件夹！', filename);
end

data = readmatrix(filename);        % 读取全部数值数据
[M, Q] = size(data);                % M = 特征数 + 1，Q = 样本数

if M < 2
    error('Excel至少需要2行（至少1个特征 + 1行输出）');
end

%% 2. 分离特征矩阵 X 和 输出向量 Y
N = M - 1;                          % 特征数量
X = data(1:N, :)';                  % 转置成标准格式：Q×N（样本×特征）
Y = data(end, :)';                  % Q×1 输出向量

fprintf('数据读取完成：%d 个样本，%d 个特征\n', Q, N);

if N > 12
    warning('特征数 N=%d 较大（2^N 计算量大），建议先进行特征选择！', N);
end

%% 3. 交互测度核心计算（完整算法）
numSubsets = 2^N - 1;               % 非空子集总数

% ================== 中位数对齐归一化（更鲁棒） ==================
M_median = median(X, 1);            % 每列中位数
S_mad    = mad(X, 1);               % 中位数绝对偏差
S_mad(S_mad == 0) = 1;              % 防止除零
G = (X - M_median) ./ S_mad;        % 归一化矩阵 G（Q×N）

% ================== 构建子集乘积扩展矩阵 Z ==================
Z = zeros(Q, numSubsets);
subset_map = cell(numSubsets, 1);

for k = 1:numSubsets
    bits = bitget(k, 1:N);          % 二进制表示该子集
    selected = find(bits);
    subset_map{k} = selected;
    
    if ~isempty(selected)
        Z(:, k) = prod(G(:, selected), 2);   % 该子集所有特征的乘积（交互项）
    end
end

% 加入常数项（对应空集）
Z_full = [ones(Q, 1), Z];

% ================== 最小二乘求解交互测度 μ ==================
mu_full = Z_full \ Y;               % 最小二乘解
e       = mu_full(1);               % 常数项
mu      = mu_full(2:end);           % 各子集交互测度（关联度）

%% 4. 输出结果（按关联度绝对值排序，前10个最重要的子集）
[muSorted, idx] = sort(abs(mu), 'descend');

fprintf('\n=== 交互测度结果（特征关联度） ===\n');
fprintf('常数项 e = %.6f\n\n', e);
fprintf('前10个最重要的特征子集（|μ| 降序）:\n');
for i = 1:min(10, length(idx))
    subset_str = mat2str(subset_map{idx(i)});
    fprintf('  子集 %-15s (k=%3d) → μ = %9.6f  |μ| = %.6f\n', ...
            subset_str, idx(i), mu(idx(i)), muSorted(i));
end

%% 5. 保存完整结果到 MAT 文件（方便后续使用）
save('interaction_measure_result.mat', 'mu', 'subset_map', 'e', 'X', 'Y', 'N', 'Q');

fprintf('\n计算完成！全部结果已保存为 interaction_measure_result.mat\n');
fprintf('你可以直接 load("interaction_measure_result.mat") 查看 mu 和 subset_map\n');