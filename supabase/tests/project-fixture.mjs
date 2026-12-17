export const projectForm = (id,extra={}) => ({
  id,title:'Campus project',description:'Build a shared tool',outcome:'A usable prototype',skills:'Flutter, SQL',
  roles:'Developer, Designer',capacity:3,categoryId:'08000000-0000-4000-8000-000000000051',difficulty:'Intermediate',...extra
});
export const applicationForm = (id,reason='Join the design team') => ({id,skills:'Flutter',preferredRole:'Developer',experience:'A collaborative lab',reason});
