import type { BootstrapTask } from "./bootstrap.types"

const tasks:BootstrapTask[]=[]

export function registerBootstrap(

    task:BootstrapTask

){

    tasks.push(task)

}

export function runBootstrap(){

    for(const task of tasks){

        task.execute()

    }

}
