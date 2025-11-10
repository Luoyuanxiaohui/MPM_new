function makeVtkMP(mpC,sig,p,rho,uvw,mpFileName)

%VTK output file generation: material point data (Tecplot compatible)
%--------------------------------------------------------------------------
% Author: William Coombs (Modified by Zi-Qi Luo for Tecplot compatibility)
% Date:   04/04/2020 (Modified: 2025/11)
% Description:
% Function to generate a VTK file containing the material point data.
% Optimized for Tecplot compatibility.
%
%--------------------------------------------------------------------------
% MAKEVTKMP(mpC,sig,uvw,mpFileName)
%--------------------------------------------------------------------------
% Input(s):
% mpC        - material point coordinates (nmp,nD)
% sig        - material point stresses (nmp,6)
% uvw        - material point displacements (nmp,nD)
% mpFileName - VTK file name, for example 'mpData.vtk'  
%--------------------------------------------------------------------------
% See also:
% 
%--------------------------------------------------------------------------

[nmp,nD]=size(mpC);                                                         % number of material points and dimensions
nsig = size(sig,2);

fid=fopen(mpFileName,'w');
fprintf(fid,'# vtk DataFile Version 2.0\n');
fprintf(fid,'MATLAB generated vtk file for Tecplot, WMC/ZQL\n');
fprintf(fid,'ASCII\n');
fprintf(fid,'DATASET UNSTRUCTURED_GRID\n');
fprintf(fid,'POINTS %i double\n',nmp);

%% position output 
if nD<3
    mpC = [mpC zeros(nmp,3-nD)];  
end
fprintf(fid,'%f %f %f \n',mpC');
fprintf(fid,'\n');

fprintf(fid,'POINT_DATA %i\n',nmp);

% 添加单元定义以确保Tecplot正确识别为点云数据
fprintf(fid,'CELLS %i %i\n', nmp, nmp*2);
for i = 1:nmp
    fprintf(fid,'1 %i\n', i-1);  % VTK索引从0开始
end
fprintf(fid,'\n');

fprintf(fid,'CELL_TYPES %i\n', nmp);
for i = 1:nmp
    fprintf(fid,'1\n');  % 1 = VTK_VERTEX
end
fprintf(fid,'\n');

%% stress output
if nsig<6
    sig = [sig,zeros(nmp,6-nsig)];
end
fprintf(fid,'SCALARS sigma_xx FLOAT %i\n',1);
fprintf(fid,'LOOKUP_TABLE default\n');
fprintf(fid,'%f\n',sig(:,1));
fprintf(fid,'\n');

fprintf(fid,'SCALARS sigma_yy FLOAT %i\n',1);
fprintf(fid,'LOOKUP_TABLE default\n');
fprintf(fid,'%f\n',sig(:,2));
fprintf(fid,'\n');

fprintf(fid,'SCALARS sigma_zz FLOAT %i\n',1);
fprintf(fid,'LOOKUP_TABLE default\n');
fprintf(fid,'%f\n',sig(:,3));
fprintf(fid,'\n');

fprintf(fid,'SCALARS sigma_xy FLOAT %i\n',1);
fprintf(fid,'LOOKUP_TABLE default\n');
fprintf(fid,'%f\n',sig(:,4));
fprintf(fid,'\n');

fprintf(fid,'SCALARS sigma_yz FLOAT %i\n',1);
fprintf(fid,'LOOKUP_TABLE default\n');
fprintf(fid,'%f\n',sig(:,5));
fprintf(fid,'\n');

fprintf(fid,'SCALARS sigma_zx FLOAT %i\n',1);
fprintf(fid,'LOOKUP_TABLE default\n');
fprintf(fid,'%f\n',sig(:,6));
fprintf(fid,'\n');

%% presure output
fprintf(fid,'SCALARS P FLOAT %i\n',1);
    fprintf(fid,'LOOKUP_TABLE default\n');
    fprintf(fid,'%f\n',p);
    fprintf(fid,'\n');
    
%% presure output
fprintf(fid,'SCALARS rho FLOAT %i\n',1);
    fprintf(fid,'LOOKUP_TABLE default\n');
    fprintf(fid,'%f\n',rho);
    fprintf(fid,'\n');
%% displacement output
if nD==3
    fprintf(fid,'SCALARS u_x FLOAT %i\n',1);
    fprintf(fid,'LOOKUP_TABLE default\n');
    fprintf(fid,'%f\n',uvw(:,1));
    fprintf(fid,'\n');
    
    fprintf(fid,'SCALARS u_y FLOAT %i\n',1);
    fprintf(fid,'LOOKUP_TABLE default\n');
    fprintf(fid,'%f\n',uvw(:,2));
    fprintf(fid,'\n');
    
    fprintf(fid,'SCALARS u_z FLOAT %i\n',1);
    fprintf(fid,'LOOKUP_TABLE default\n');
    fprintf(fid,'%f\n',uvw(:,3));
    fprintf(fid,'\n');
elseif nD==2
    fprintf(fid,'SCALARS u_x FLOAT %i\n',1);
    fprintf(fid,'LOOKUP_TABLE default\n');
    fprintf(fid,'%f\n',uvw(:,1));
    fprintf(fid,'\n');
    
    fprintf(fid,'SCALARS u_y FLOAT %i\n',1);
    fprintf(fid,'LOOKUP_TABLE default\n');
    fprintf(fid,'%f\n',uvw(:,2));
    fprintf(fid,'\n');
elseif nD==1
    fprintf(fid,'SCALARS u_x FLOAT %i\n',1);
    fprintf(fid,'LOOKUP_TABLE default\n');
    fprintf(fid,'%f\n',uvw);
    fprintf(fid,'\n');
end
fclose('all');
end