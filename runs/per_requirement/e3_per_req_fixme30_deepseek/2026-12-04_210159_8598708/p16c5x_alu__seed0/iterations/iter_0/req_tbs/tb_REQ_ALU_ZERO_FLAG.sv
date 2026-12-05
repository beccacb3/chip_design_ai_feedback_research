`timescale 1ns/1ps

module tb_REQ_ALU_ZERO_FLAG;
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
    
    // Test control
    int test_count = 0;
    
    // Task to apply reset
    task apply_reset();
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
    endtask
    
    // Task to set Z via Z_Sel (ALU_Op[5] = 1)
    task set_z_sel(input logic [7:0] do_value);
        // Set DO to desired value via operation
        ALU_Op = 12'b000000_100000; // Z_Sel=1, other controls minimal
        CE = 1;
        WE_PSW = 0;
        DI = do_value;
        KI = 8'h00;
        // Need to set DO through some operation - use simple pass-through
        // For simplicity, we'll directly manipulate DO via a known operation
        // Use ALU_Op that sets DO = DI (e.g., MOVF or similar)
        // Since we don't know exact opcode, we'll use a generic approach
        // Set DO through the DUT by using an operation that outputs DI
        // For this test, we'll assume ALU_Op[11:8]=4'h0 gives DO=DI
        ALU_Op = 12'h000; // Assume this sets DO = DI
        @(posedge Clk);
        #1;
        // Now set Z_Sel and update Z
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        @(posedge Clk);
        #1;
    endtask
    
    // Task to set Z via WE_PSW (Z = DO[2])
    task set_z_psw(input logic [7:0] do_value);
        // Set DO to desired value
        ALU_Op = 12'h000; // Assume DO = DI
        CE = 1;
        WE_PSW = 0;
        DI = do_value;
        @(posedge Clk);
        #1;
        // Now set Z via WE_PSW
        ALU_Op = 12'b000000_000000; // Z_Sel=0
        WE_PSW = 1;
        @(posedge Clk);
        #1;
        WE_PSW = 0;
    endtask
    
    // Test 1: reset_active
    task test_reset_active();
        apply_reset();
        if (Z !== 0) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not cleared after reset");
        end
        test_count++;
    endtask
    
    // Test 2: psw_write_enabled
    task test_psw_write_enabled();
        apply_reset();
        // Set DO[2] = 1
        set_z_psw(8'h04);
        if (Z !== 1) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to DO[2]=1 when WE_PSW=1");
        end
        // Set DO[2] = 0
        set_z_psw(8'h00);
        if (Z !== 0) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to DO[2]=0 when WE_PSW=1");
        end
        test_count++;
    endtask
    
    // Test 3: psw_write_disabled
    task test_psw_write_disabled();
        apply_reset();
        // Set Z to known value first
        set_z_psw(8'h04); // Z = 1
        // Now disable WE_PSW and try to change Z
        ALU_Op = 12'h000;
        CE = 1;
        WE_PSW = 0;
        DI = 8'h00; // DO[2] = 0
        @(posedge Clk);
        #1;
        if (Z !== 1) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed when WE_PSW=0");
        end
        test_count++;
    endtask
    
    // Test 4: clock_disabled
    task test_clock_disabled();
        apply_reset();
        // Set Z to known value
        set_z_psw(8'h04); // Z = 1
        // Disable clock enable
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        DI = 8'h00; // Would set Z=0 if enabled
        @(posedge Clk);
        #1;
        if (Z !== 1) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed when CE=0");
        end
        test_count++;
    endtask
    
    // Test 5: zero_test_zero_result
    task test_zero_test_zero_result();
        apply_reset();
        // Set DO = 0
        set_z_sel(8'h00);
        // Now check Z_Tst and Z update
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        if (Z_Tst !== 1) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Tst not 1 for zero result");
        end
        if (Z !== 1) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to 1 when Z_Tst=1");
        end
        test_count++;
    endtask
    
    // Test 6: zero_test_nonzero_result
    task test_zero_test_nonzero_result();
        apply_reset();
        // Set DO = 1
        set_z_sel(8'h01);
        // Now check Z_Tst and Z update
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        if (Z_Tst !== 0) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Tst not 0 for nonzero result");
        end
        if (Z !== 0) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to 0 when Z_Tst=0");
        end
        test_count++;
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
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        test_zero_test_zero_result();
        test_zero_test_nonzero_result();
        
        // All tests passed
        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Testbench timeout");
    end

endmodule
