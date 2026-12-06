module tb_REQ_ALU_CARRY_FLAG;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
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
    
    // Helper task to apply stimulus and wait for clock edge
    task apply_and_wait(input logic rst_val, ce_val, we_psw_val,
                        input logic [11:0] alu_op_val,
                        input logic [7:0] di_val, ki_val,
                        output logic c_out);
        begin
            @(negedge Clk);
            Rst = rst_val;
            CE = ce_val;
            WE_PSW = we_psw_val;
            ALU_Op = alu_op_val;
            DI = di_val;
            KI = ki_val;
            @(posedge Clk);
            @(negedge Clk);
            c_out = C;
        end
    endtask
    
    // Helper task to set C flag to known state using PSW write
    // Uses ALU_Op with C_Sel=0 (bit 3=0) and DI passed through to DO
    task set_c_flag(input logic value);
        logic c_out;
        begin
            // Use ALU_Op that passes DI to DO (e.g., move operation)
            // C_Sel=0 (bit 3=0), WE_PSW=1 to load DO[0] into C
            apply_and_wait(0, 1, 1, 12'h000, {7'b0, value}, 8'h00, c_out);
            if (c_out !== value)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C flag to %0d (got %0d)", value, c_out);
        end
    endtask
    
    // Test scenario: reset_active
    task test_reset_active();
        logic c_out;
        begin
            // First set C flag to known non-zero state
            set_c_flag(1);
            
            // Now apply reset
            apply_and_wait(1, 1, 1, 12'h000, 8'h00, 8'h00, c_out);
            if (c_out !== 0)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C flag (got %0d)", c_out);
        end
    endtask
    
    // Test scenario: carry_from_addition
    task test_carry_from_addition();
        logic c_out;
        begin
            // Test addition with carry: A=0xFF, B=0x01
            // ALU_Op with C_Sel set (bit 3=1) for addition
            apply_and_wait(0, 1, 1, 12'h008, 8'hFF, 8'h01, c_out);
            if (c_out !== 1)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition carry not set correctly (got %0d)", c_out);
            
            // Test no carry case: A=0x01, B=0x01
            apply_and_wait(0, 1, 1, 12'h008, 8'h01, 8'h01, c_out);
            if (c_out !== 0)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition carry incorrectly set (got %0d)", c_out);
        end
    endtask
    
    // Test scenario: psw_write_enabled
    task test_psw_write_enabled();
        logic c_out;
        begin
            // Set C flag via PSW write (DO[0] = 1)
            // ALU_Op with C_Sel=0, WE_PSW=1
            apply_and_wait(0, 1, 1, 12'h000, 8'h01, 8'h00, c_out);
            if (c_out !== 1)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write did not set C flag (got %0d)", c_out);
            
            // Clear C flag via PSW write (DO[0] = 0)
            apply_and_wait(0, 1, 1, 12'h000, 8'h00, 8'h00, c_out);
            if (c_out !== 0)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write did not clear C flag (got %0d)", c_out);
        end
    endtask
    
    // Test scenario: psw_write_disabled
    task test_psw_write_disabled();
        logic c_out;
        begin
            // First set C flag
            set_c_flag(1);
            
            // Now try to change C with WE_PSW=0, should hold
            apply_and_wait(0, 1, 0, 12'h000, 8'h00, 8'h00, c_out);
            if (c_out !== 1)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] C flag changed when WE_PSW=0 (got %0d)", c_out);
        end
    endtask
    
    // Test scenario: clock_disabled
    task test_clock_disabled();
        logic c_out;
        begin
            // First set C flag
            set_c_flag(1);
            
            // Now disable clock enable, C should hold
            apply_and_wait(0, 0, 1, 12'h000, 8'h00, 8'h00, c_out);
            if (c_out !== 1)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] C flag changed when CE=0 (got %0d)", c_out);
        end
    endtask
    
    // Test scenario: carry_from_shift_right
    task test_carry_from_shift_right();
        logic c_out;
        begin
            // Shift right: A[0] should be captured in C
            // S_Dir=0 (bit 4=0) for right shift, C_Sel=1 (bit 3=1)
            // ALU_Op: 12'h008 (C_Sel=1, S_Dir=0)
            apply_and_wait(0, 1, 1, 12'h008, 8'h01, 8'h00, c_out);
            if (c_out !== 1)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Right shift carry not captured (got %0d)", c_out);
            
            // Test with A[0]=0
            apply_and_wait(0, 1, 1, 12'h008, 8'h00, 8'h00, c_out);
            if (c_out !== 0)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Right shift carry incorrectly set (got %0d)", c_out);
        end
    endtask
    
    // Test scenario: carry_from_shift_left
    task test_carry_from_shift_left();
        logic c_out;
        begin
            // Shift left: A[7] should be captured in C
            // S_Dir=1 (bit 4=1) for left shift, C_Sel=1 (bit 3=1)
            // ALU_Op: 12'h018 (C_Sel=1, S_Dir=1)
            apply_and_wait(0, 1, 1, 12'h018, 8'h80, 8'h00, c_out);
            if (c_out !== 1)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Left shift carry not captured (got %0d)", c_out);
            
            // Test with A[7]=0
            apply_and_wait(0, 1, 1, 12'h018, 8'h00, 8'h00, c_out);
            if (c_out !== 0)
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Left shift carry incorrectly set (got %0d)", c_out);
        end
    endtask
    
    // Main test flow
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Wait for initial reset
        @(negedge Clk);
        Rst = 1;
        @(posedge Clk);
        @(negedge Clk);
        Rst = 0;
        
        // Run all test scenarios
        test_reset_active();
        test_carry_from_addition();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        test_carry_from_shift_right();
        test_carry_from_shift_left();
        
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Testbench timeout");
    end
    
endmodule
