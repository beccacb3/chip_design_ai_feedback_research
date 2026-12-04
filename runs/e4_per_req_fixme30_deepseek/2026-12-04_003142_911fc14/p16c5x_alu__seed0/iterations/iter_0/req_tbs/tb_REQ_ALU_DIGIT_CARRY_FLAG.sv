`timescale 1ns/1ps

module tb_REQ_ALU_DIGIT_CARRY_FLAG;
    // DUT signals
    reg Rst, Clk, CE, WE_PSW;
    reg [11:0] ALU_Op;
    reg [7:0] DI, KI;
    wire [7:0] DO;
    wire Z_Tst, g;
    wire [7:0] W;
    wire Z, DC, C;
    
    // Testbench control
    integer errors = 0;
    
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
    
    // Task to apply reset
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
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for clock edge and sample
    task wait_and_sample();
        begin
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to set up addition operation with specific carry
    task setup_addition(input [7:0] a_val, input [7:0] b_val, input cin);
        begin
            // Set ALU_Op for addition with DC_Sel = 1 (ALU_Op[5:4] = 2'b11)
            ALU_Op = 12'b0000_1100_0000; // Addition operation with DC_Sel set
            DI = a_val;
            KI = b_val;
            // Note: The actual addition operands depend on internal selection
            // We'll use DI and KI as operands
            CE = 1;
            WE_PSW = 0;
        end
    endtask
    
    // Test 1: Reset clears DC
    task test_reset_active();
        begin
            $display("Testing reset_active...");
            apply_reset();
            if (DC !== 0) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not cleared after reset");
            end
        end
    endtask
    
    // Test 2: DC_Sel set - DC gets C3 (carry from lower nibble addition)
    task test_digit_carry_selected();
        reg [7:0] a_val, b_val;
        reg expected_c3;
        begin
            $display("Testing digit_carry_selected...");
            apply_reset();
            
            // Test case 1: Lower nibble addition produces carry (e.g., 0x0F + 0x01)
            a_val = 8'h0F;
            b_val = 8'h01;
            setup_addition(a_val, b_val, 0);
            wait_and_sample();
            // Expected C3 = carry from bit 3 addition = 1 (0xF + 0x1 = 0x10)
            expected_c3 = 1;
            if (DC !== expected_c3) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not set to C3 when DC_Sel=1, expected %0d got %0d", expected_c3, DC);
            end
            
            // Test case 2: Lower nibble addition without carry (e.g., 0x05 + 0x02)
            a_val = 8'h05;
            b_val = 8'h02;
            setup_addition(a_val, b_val, 0);
            wait_and_sample();
            expected_c3 = 0;
            if (DC !== expected_c3) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not set to C3 when DC_Sel=1, expected %0d got %0d", expected_c3, DC);
            end
        end
    endtask
    
    // Test 3: WE_PSW set - DC gets DO[1]
    task test_psw_write_enabled();
        reg [7:0] do_val;
        begin
            $display("Testing psw_write_enabled...");
            apply_reset();
            
            // Set up operation where DC_Sel = 0 and WE_PSW = 1
            // Use a simple move operation or logical operation
            ALU_Op = 12'b0000_0000_0000; // DC_Sel = 0
            CE = 1;
            WE_PSW = 1;
            DI = 8'h02; // DO[1] = 1
            KI = 8'h00;
            wait_and_sample();
            
            // Expected DC = DO[1] = 1
            if (DC !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not set to DO[1] when WE_PSW=1, expected 1 got %0d", DC);
            end
            
            // Test with DO[1] = 0
            apply_reset();
            ALU_Op = 12'b0000_0000_0000;
            CE = 1;
            WE_PSW = 1;
            DI = 8'h00; // DO[1] = 0
            KI = 8'h00;
            wait_and_sample();
            
            if (DC !== 0) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not set to DO[1] when WE_PSW=1, expected 0 got %0d", DC);
            end
        end
    endtask
    
    // Test 4: WE_PSW disabled - DC retains value
    task test_psw_write_disabled();
        begin
            $display("Testing psw_write_disabled...");
            apply_reset();
            
            // First set DC to known value
            ALU_Op = 12'b0000_0000_0000;
            CE = 1;
            WE_PSW = 1;
            DI = 8'h02; // Set DC = 1
            KI = 8'h00;
            wait_and_sample();
            
            if (DC !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Failed to initialize DC to 1");
            end
            
            // Now disable WE_PSW and change DO[1]
            ALU_Op = 12'b0000_0000_0000;
            CE = 1;
            WE_PSW = 0;
            DI = 8'h00; // DO[1] = 0, but should not affect DC
            KI = 8'h00;
            wait_and_sample();
            
            if (DC !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC changed when WE_PSW=0, expected 1 got %0d", DC);
            end
        end
    endtask
    
    // Test 5: CE low - DC retains value
    task test_clock_disabled();
        begin
            $display("Testing clock_disabled...");
            apply_reset();
            
            // Set DC to known value
            ALU_Op = 12'b0000_0000_0000;
            CE = 1;
            WE_PSW = 1;
            DI = 8'h02; // Set DC = 1
            KI = 8'h00;
            wait_and_sample();
            
            if (DC !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Failed to initialize DC to 1");
            end
            
            // Disable CE and try to change DC
            CE = 0;
            WE_PSW = 1;
            DI = 8'h00; // Would set DC = 0 if enabled
            ALU_Op = 12'b0000_1100_0000; // DC_Sel = 1
            wait_and_sample();
            
            if (DC !== 1) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC changed when CE=0, expected 1 got %0d", DC);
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
        
        // Run tests
        test_reset_active();
        test_digit_carry_selected();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        
        // All tests passed
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Testbench timeout");
    end

endmodule
