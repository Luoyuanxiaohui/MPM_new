function makeVtk(coord,meshName)

%VTK output file generation: mesh data
%--------------------------------------------------------------------------
% Author: William Coombs
% Date:   03/04/2020
% Description:
% Function to generate a VTK file containing the background mesh data.
%
%--------------------------------------------------------------------------
% MAKEVTK(coord,etpl,meshName)
%--------------------------------------------------------------------------
% Input(s):
% coord    - coordinates of the grid nodes (nodes,nD)
% etpl     - element topology (nels,nen) 
% uvw      - incremental deformations (nodes*nD,1)
% meshName - VTK file name, for example 'mesh.vtk'  
%--------------------------------------------------------------------------
% See also:
% 

%% Generation of vtk file
[nodes,nD]=size(coord);

fid=fopen(meshName,'wt');
fprintf(fid,'# vtk DataFile Version 2.0\n');
fprintf(fid,'MATLAB generated vtk file, WMC\n');
fprintf(fid,'ASCII\n');
fprintf(fid,'DATASET UNSTRUCTURED_GRID\n');
fprintf(fid,'POINTS %i double\n',nodes);

%% nodal coordinates
if nD<3
    coord = [coord zeros(nodes,3-nD)];  
end
fprintf(fid,'%f %f %f \n',coord');
fprintf(fid,'\n');


fclose('all');
end