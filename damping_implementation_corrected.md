# 人工阻尼实现计划（修正版）

## 内力方向分析

### 当前代码内力定义
在 [`Standard_Mapping.m`](Utilities/Mapping/Standard_Mapping.m:75) 中：
```matlab
stress_force = -particle_volume * (stress_tensor * valid_gradients(k,:)')';
Grid.grid_internal_force(valid_indices(k), :) = Grid.grid_internal_force(valid_indices(k), :) + stress_force;
```

**关键发现**：内力已经包含了负号，即：
- `grid_internal_force` = -应力力

### 净力计算修正
由于内力已经包含负号，净力应该是：
```
净力 = 外力 + 内力 = grid_external_force + grid_internal_force
```

### 阻尼公式修正
根据内力方向定义，阻尼公式应调整为：
```
f_{i I}^{damp} = ζ * sign(˙u_{i I}) * |f_{i I}^{ext} + f_{i I}^{int}|
m_{i I} \ddot{u}_{i I} = f_{i I}^{ext} + f_{i I}^{int} + f_{i I}^{damp}
```

## 实现步骤

### 1. 修改 Grid_2D.m 中的 update_grid_velocity 方法

需要修改 [`update_grid_velocity`](Core/Grid_2D.m:246) 方法：

```matlab
function obj = update_grid_velocity(obj, dtime)
    % 动量方程: m_{iI} \ddot{u}_{iI} = f_{iI}^{ext} + f_{iI}^{int} + f_{iI}^{damp}
    % 阻尼力公式: f_{iI}^{damp} = ζ * sign(\dot{u}_{iI}) * |f_{iI}^{ext} + f_{iI}^{int}|
    % 注意: 内力 grid_internal_force 已经包含负号
    
    for i = 1:obj.grid_node_num
        if obj.grid_mass(i) > 1e-16
            % 计算净力（外力 + 内力）
            net_force_x = obj.grid_external_force(i, 1) + obj.grid_internal_force(i, 1);
            net_force_y = obj.grid_external_force(i, 2) + obj.grid_internal_force(i, 2);
            
            % 如果阻尼系数大于0，计算阻尼力
            if obj.damping_coefficient > 0
                % 计算阻尼力分量
                damping_force_x = obj.damping_coefficient * abs(net_force_x) * sign(obj.grid_velocity(i, 1));
                damping_force_y = obj.damping_coefficient * abs(net_force_y) * sign(obj.grid_velocity(i, 2));
                
                % 总力 = 净力 + 阻尼力
                total_force_x = net_force_x + damping_force_x;
                total_force_y = net_force_y + damping_force_y;
            else
                % 无阻尼情况
                total_force_x = net_force_x;
                total_force_y = net_force_y;
            end
            
            % 更新速度
            obj.grid_velocity(i, 1) = obj.grid_momentum(i, 1) / obj.grid_mass(i) + ...
                total_force_x / obj.grid_mass(i) * dtime;
            obj.grid_velocity(i, 2) = obj.grid_momentum(i, 2) / obj.grid_mass(i) + ...
                total_force_y / obj.grid_mass(i) * dtime;
        end
    end
end
```

### 2. 修改 get_total_force 方法

需要修正 [`get_total_force`](Core/Grid_2D.m:257) 方法：

```matlab
function total_force = get_total_force(obj)
    % 计算网格节点的总力：总力 = 外力 + 内力
    % 注意: 内力 grid_internal_force 已经包含负号
    total_force = obj.grid_external_force + obj.grid_internal_force;
end
```

## 物理意义验证

### 当前内力定义
- `grid_internal_force` = -应力力
- 这符合物理直觉：内力抵抗变形，方向与应力力相反

### 阻尼力方向
- 阻尼力方向：与速度方向相反
- 阻尼力大小：与净力大小成正比
- 物理意义：耗散能量，抑制振荡

## 与参考代码对比

参考代码中的净力计算：
```matlab
funb_x = Grid.Fext(i, j, 1) + Grid.Fmg(i, j, 1) - Grid.Fint(i, j, 1);
```

这里 `Fint` 是正的应力力，所以需要减去。

在我们的代码中，`grid_internal_force` 已经是负的应力力，所以需要加上。

**结论**：两种实现方式在数学上是等价的，只是内力符号约定不同。