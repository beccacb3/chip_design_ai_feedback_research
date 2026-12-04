`timescale 1ns/1ps

module tb_REQ_ALU_CARRY_FLAG;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
    // Control bit positions (from specification)
    localparam C_SEL_BIT = 3;  // Bit 3: C flag source selection
    localparam S_DIR_BIT = 4;  // Bit 4: shift direction (1=left, 0=right)
    localparam WE_W_BIT  = 5;  // Bit 5: W register write enable
    
    // DUT instantiation
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task: apply reset
    task apply_reset();
        begin
            Rst = 1;
            CE = 0;
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(posedge Clk);
            #1;
            Rst = 0;
        end
    endtask
    
    // Task: run one clock cycle with given inputs
    task run_cycle(input logic rst_val, input logic ce_val, input logic we_psw_val,
                   input logic [11:0] alu_op_val, input logic [7:0] di_val, input logic [7:0] ki_val);
        begin
            Rst = rst_val;
            CE = ce_val;
            WE_PSW = we_psw_val;
            ALU_Op = alu_op_val;
            DI = di_val;
            KI = ki_val;
            @(posedge Clk);
            #1; // Sample after settling
        end
    endtask
    
    // Task: set C to 1 using addition with carry (0xFF + 0x01)
    task set_c_to_one();
        begin
            // Addition with C_Sel set: A=DI=0xFF, B=W (initially 0), Y=B, X=A+Y+0 = 0xFF
            // To get carry, need A=0xFF and B=0x01. Use KI as B? 
            // Per spec, A is selected between KI and DI, B is W or zero.
            // For addition, use DI as A and KI as B? Spec says A_Sel selects between KI and DI.
            // We'll use DI=0xFF, KI=0x01, and set ALU_Op for addition with C_Sel.
            // Assume addition uses A=DI, B=KI (or W). We'll try DI=0xFF, KI=0x01.
            run_cycle(0, 1, 1, (12'h001) | (1 << C_SEL_BIT), 8'hFF, 8'h01);
            // Check if C became 1
            if (C !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Could not set C to 1 via addition");
            end
        end
    endtask
    
    // Test 1: reset_active
    task test_reset_active();
        begin
            apply_reset();
            set_c_to_one();
            // Apply reset
            run_cycle(1, 0, 0, 12'h000, 8'h00, 8'h00);
            if (C !== 0) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C");
            end
        end
    endtask
    
    // Test 2: carry_from_addition
    task test_carry_from_addition();
        begin
            apply_reset();
            // Addition with carry: 0xFF + 0x01 = 0x100, C_Sel set
            run_cycle(0, 1, 1, (12'h001) | (1 << C_SEL_BIT), 8'hFF, 8'h01);
            if (C !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition carry not set (expected 1, got %0d)", C);
            end
            // Addition without carry: 0x0F + 0x01 = 0x10
            run_cycle(0, 1, 1, (12'h001) | (1 << C_SEL_BIT), 8'h0F, 8'h01);
            if (C !== 0) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition carry not cleared (expected 0, got %0d)", C);
            end
        end
    endtask
    
    // Test 3: psw_write_enabled
    task test_psw_write_enabled();
        begin
            apply_reset();
            set_c_to_one();
            // Test PSW write with DO[0]=0, C_Sel=0, WE_PSW=1
            // Need to set DO[0]=0. Use an operation that sets DO=0.
            // Use a simple load or move operation. We'll use ALU_Op with no C_Sel.
            run_cycle(0, 1, 1, 12'h002, 8'h00, 8'h00); // Assume op 0x002 sets DO=DI
            if (C !== 0) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write did not load DO[0]=0 into C");
            end
            // Test with DO[0]=1
            run_cycle(0, 1, 1, 12'h002, 8'h01, 8'h00);
            if (C !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write did not load DO[0]=1 into C");
            end
        end
    endtask
    
    // Test 4: psw_write_disabled
    task test_psw_write_disabled();
        begin
            apply_reset();
            set_c_to_one();
            // Try to change C with WE_PSW=0, C_Sel=0
            run_cycle(0, 1, 0, 12'h002, 8'h00, 8'h00);
            if (C !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] C changed when WE_PSW=0");
            end
        end
    endtask
    
    // Test 5: clock_disabled
    task test_clock_disabled();
        begin
            apply_reset();
            set_c_to_one();
            // Try to change C with CE=0, WE_PSW=1, C_Sel=0
            run_cycle(0, 0, 1, 12'h002, 8'h00, 8'h00);
            if (C !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] C changed when CE=0");
            end
        end
    endtask
    
    // Test 6: carry_from_shift_right
    task test_carry_from_shift_right();
        begin
            apply_reset();
            // Load W with 0x01 (A[0]=1) using WE_W
            run_cycle(0, 1, 1, (12'h003) | (1 << WE_W_BIT), 8'h00, 8'h01);
            // Shift right with S_Dir=0, C_Sel=1
            run_cycle(0, 1, 1, (12'h004) | (1 << C_SEL_BIT), 8'h00, 8'h00);
            if (C !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right did not set C from A[0]");
            end
            // Load W with 0x00
            run_cycle(0, 1, 1, (12'h003) | (1 << WE_W_BIT), 8'h00, 8'h00);
            // Shift right with A[0]=0
            run_cycle(0, 1, 1, (12'h004) | (1 << C_SEL_BIT), 8'h00, 8'h00);
            if (C !== 0) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right did not clear C from A[0]");
            end
        end
    endtask
    
    // Test 7: carry_from_shift_left
    task test_carry_from_shift_left();
        begin
            apply_reset();
            // Load W with 0x80 (A[7]=1)
            run_cycle(0, 1, 1, (12'h003) | (1 << WE_W_BIT), 8'h00, 8'h80);
            // Shift left with S_Dir=1, C_Sel=1
            run_cycle(0, 1, 1, (12'h004) | (1 << C_SEL_BIT) | (1 << S_DIR_BIT), 8'h00, 8'h00);
            if (C !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left did not set C from A[7]");
            end
            // Load W with 0x00
            run_cycle(0, 1, 1, (12'h003) | (1 << WE_W_BIT), 8'h00, 8'h00);
            // Shift left with A[7]=0
            run_cycle(0, 1, 1, (12'h004) | (1 << C_SEL_BIT) | (1 << S_DIR_BIT), 8'h00, 8'h00);
            if (C !== 0) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left did not clear C from A[7]");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Run all tests
        test_reset_active();
        test_carry_from_addition();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        test_carry_from_shift_right();
        test_carry_from_shift_left();
        
        // All tests passed
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Testbench timeout");
    end

endmodule
