`timescale 1ns / 1ps

module tb_arm_single_cycle;

    reg         clk;
    reg         reset;
    wire [31:0] pc;
    wire [31:0] instr;
    wire [31:0] alu_out;
    wire [31:0] write_data;
    wire [31:0] read_data;
    wire        mem_write;

    integer i;

    arm_single_cycle uut (
        .clk(clk),
        .reset(reset),
        .pc(pc),
        .instr(instr),
        .alu_out(alu_out),
        .write_data(write_data),
        .read_data(read_data),
        .mem_write(mem_write)
    );

    // Tạo xung nhịp 100 MHz (Chu kỳ 10ns)
    always #5 clk = ~clk;

    // In theo thời gian thực tại sườn lên xung nhịp (khi không bị reset)
    always @(posedge clk) begin
        if (!reset) begin
            $display("[Time %0t ns] PC = %2d (0x%02h) | Instr = 0x%08h | ALU_Out = %d | WriteData = %d | ReadData = %d | MemWrite = %b", 
                     $time, pc, pc, instr, alu_out, write_data, read_data, mem_write);
        end
    end

    initial begin
        // 1. Tín hiệu khởi tạo
        clk = 0;
        reset = 1;

        // 2. Xóa sạch rác IMEM bằng NOP (MOV R0, R0) và xóa DMEM về 0
        for (i = 0; i < 64; i = i + 1) begin
            uut.instruction_memory.RAM[i] = 32'hE1A00000;
            uut.data_memory.RAM[i]        = 32'h00000000;
        end

        // 3. Nạp kịch bản lệnh kiểm thử đầy đủ (ALU, STR, LDR, Branch)
        // PC = 0  (0x00): MOV R1, #10       => R1 = 10
        uut.instruction_memory.RAM[0] = 32'hE3A0100A;

        // PC = 4  (0x04): MOV R2, #5        => R2 = 5
        uut.instruction_memory.RAM[1] = 32'hE3A02005;

        // PC = 8  (0x08): ADD R3, R1, R2    => R3 = 10 + 5 = 15
        uut.instruction_memory.RAM[2] = 32'hE0813002;

        // PC = 12 (0x0C): SUB R4, R1, R2    => R4 = 10 - 5 = 5
        uut.instruction_memory.RAM[3] = 32'hE0414002;

        // PC = 16 (0x10): AND R5, R1, R2    => R5 = 10 & 5 = 0
        uut.instruction_memory.RAM[4] = 32'hE0015002;

        // PC = 20 (0x14): ORR R6, R1, R2    => R6 = 10 | 5 = 15
        uut.instruction_memory.RAM[5] = 32'hE1816002;

        // PC = 24 (0x18): EOR R7, R1, R2    => R7 = 10 ^ 5 = 15
        uut.instruction_memory.RAM[6] = 32'hE0217002;

        // PC = 28 (0x1C): STR R3, [R1, #4]  => Ghi giá trị R3 (15) vào RAM tại địa chỉ (10 + 4 = 14)
        uut.instruction_memory.RAM[7] = 32'hE5813004;

        // PC = 32 (0x20): LDR R8, [R1, #4]  => Đọc từ RAM địa chỉ 14 vào thanh ghi R8 (R8 = 15)
        uut.instruction_memory.RAM[8] = 32'hE5918004;

        // PC = 36 (0x24): B .               => Lệnh nhảy dừng lặp an toàn tại chỗ
        uut.instruction_memory.RAM[9] = 32'hEAFFFFFE;

        // 4. Tháo reset để CPU bắt đầu chạy
        #12;
        reset = 0;

        $display("====================================================================================");
        $display("--- BAT DAU MO PHONG VAP IN DU LIEU THEO CHU KY XUNG NHIP ---");
        $display("====================================================================================");

        // Chạy mô phỏng trong 160ns để chạy hết luồng lệnh
        #160;
        
        // 5. In tổng kết tập thanh ghi và bộ nhớ RAM
        $display("\n=================================================");
        $display("--- KET QUA TAP THANH GHI (REGISTER FILE) ---");
        $display("R1 (Gia tri 1) = %d (Hex: 0x%h)", uut.registers.rf[1], uut.registers.rf[1]);
        $display("R2 (Gia tri 2) = %d (Hex: 0x%h)", uut.registers.rf[2], uut.registers.rf[2]);
        $display("-------------------------------------------------");
        $display("R3 (ADD: 10 + 5)   = %d (Ky vong: 15)", uut.registers.rf[3]);
        $display("R4 (SUB: 10 - 5)   = %d (Ky vong: 5)",  uut.registers.rf[4]);
        $display("R5 (AND: 10 & 5)   = %d (Ky vong: 0)",  uut.registers.rf[5]);
        $display("R6 (ORR: 10 | 5)   = %d (Ky vong: 15)", uut.registers.rf[6]);
        $display("R7 (EOR: 10 ^ 5)   = %d (Ky vong: 15)", uut.registers.rf[7]);
        $display("R8 (LDR tu RAM[14])= %d (Ky vong: 15)", uut.registers.rf[8]);
        $display("-------------------------------------------------");
        $display("--- KET QUA BO NHO DU LIEU (DATA MEMORY) ---");
        $display("RAM[14] (STR R3)   = %d (Ky vong: 15)", uut.data_memory.RAM[3]);
        $display("=================================================\n");

        $finish;
    end

endmodule
