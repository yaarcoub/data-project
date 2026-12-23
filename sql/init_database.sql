

/*
script to initialize the database and create the schemas
*/

-- after creating the database , we have to add three schemas 
-- bronz , silver , golde 
-- if use build containers based on docker-compose.yml file , then the database "datawarehouse" will be created automatically and we can use the following command to create the schemas


create schema bronze ;

create schema silver ;

create schema gold ;