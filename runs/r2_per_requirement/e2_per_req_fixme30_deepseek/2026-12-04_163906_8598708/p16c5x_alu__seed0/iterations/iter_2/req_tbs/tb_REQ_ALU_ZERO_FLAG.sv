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
    
    // Testbench control
    integer test_count = 0;
    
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
    
    // Task to wait for clock edge and sample
    task wait_clk();
        @(posedge Clk);
        #1;
    endtask
    
    // Task to set DO to a specific value through ALU operation
    // Uses ALU_Op=0 (likely passes DI through or similar)
    task set_do_value(input logic [7:0] do_value);
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'h000; // Operation that sets DO from DI
        DI = do_value;
        KI = 8'h00;
        wait_clk();
        // Verify DO was set correctly
        if (DO !== do_value) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] set_do_value: Expected DO=%02h, got DO=%02h", do_value, DO);
        end
    endtask
    
    // Task to set Z flag via DO[2] (WE_PSW=1, Z_Sel=0)
    task set_z_via_do2(input logic [7:0] do_value);
        // First establish DO value
        set_do_value(do_value);
        // Then apply WE_PSW to update Z from DO[2]
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'h000; // Z_Sel=0, WE_W=0
        DI = do_value;
        KI = 8'h00;
        wait_clk();
        // Verify DO still has expected value
        if (DO !== do_value) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] set_z_via_do2: Expected DO=%02h, got DO=%02h", do_value, DO);
        end
    endtask
    
    // Task to set Z via Z_Tst (Z_Sel=1)
    task set_z_via_ztst(input logic [7:0] do_value);
        // First establish DO value
        set_do_value(do_value);
        // Then apply Z_Sel to update Z from Z_Tst
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'h020; // Z_Sel=1 (bit 5), WE_W=0
        DI = do_value;
        KI = 8'h00;
        wait_clk();
        // Verify DO still has expected value
        if (DO !== do_value) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] set_z_via_ztst: Expected DO=%02h, got DO=%02h", do_value, DO);
        end
    endtask
    
    // Task to check Z value
    task check_z(input logic expected, input string scenario);
        if (Z !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %s: Expected Z=%0b, got Z=%0b", scenario, expected, Z);
        end
        test_count++;
    endtask
    
    // Task to check Z_Tst
    task check_ztst(input logic expected, input string scenario);
        if (Z_Tst !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %s: Expected Z_Tst=%0b, got Z_Tst=%0b", scenario, expected, Z_Tst);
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
        
        // Test 1: reset_active
        apply_reset();
        check_z(0, "reset_active");
        $display("PASS: reset_active");
        
        // Test 2: psw_write_enabled - set Z via DO[2]
        // First set DO to have bit 2 = 1
        set_z_via_do2(8'h04); // DO[2]=1
        check_z(1, "psw_write_enabled_set");
        
        // Now set DO to have bit 2 = 0
        set_z_via_do2(8'h00); // DO[2]=0
        check_z(0, "psw_write_enabled_clear");
        $display("PASS: psw_write_enabled");
        
        // Test 3: psw_write_disabled - Z retains value
        // Set Z to 1 first
        set_z_via_do2(8'h04);
        check_z(1, "psw_write_disabled_setup");
        
        // Now disable WE_PSW, Z should retain
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'h000; // Z_Sel=0
        DI = 8'h00; // DO[2]=0 but WE_PSW=0
        wait_clk();
        check_z(1, "psw_write_disabled_retain");
        $display("PASS: psw_write_disabled");
        
        // Test 4: clock_disabled - Z retains value
        // Set Z to 0 first
        set_z_via_do2(8'h00);
        check_z(0, "clock_disabled_setup");
        
        // Disable clock (CE=0), Z should retain
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'h000;
        DI = 8'h04; // Would set Z=1 if clock enabled
        wait_clk();
        check_z(0, "clock_disabled_retain");
        $display("PASS: clock_disabled");
        
        // Test 5: zero_test_zero_result
        // Set Z via Z_Tst when DO=0
        set_z_via_ztst(8'h00); // DO=0, Z_Tst should be 1
        check_ztst(1, "zero_test_zero_result_ztst");
        check_z(1, "zero_test_zero_result_z");
        $display("PASS: zero_test_zero_result");
        
        // Test 6: zero_test_nonzero_result
        // Set Z via Z_Tst when DO!=0
        set_z_via_ztst(8'h01); // DO=1, Z_Tst should be 0
        check_ztst(0, "zero_test_nonzero_result_ztst");
        check_z(0, "zero_test_nonzero_result_z");
        $display("PASS: zero_test_nonzero_result");
        
        // Additional edge case: Z_Sel=1 but CE=0, Z retains
        // Set Z to 1 first
        set_z_via_do2(8'h04);
        check_z(1, "ztst_ce_disabled_setup");
        
        CE = 0;
        ALU_Op = 12'h020; // Z_Sel=1
        DI = 8'h00; // Would set Z=1 if enabled
        wait_clk();
        check_z(1, "ztst_ce_disabled_retain");
        $display("PASS: ztst_ce_disabled");
        
        // Edge case: Z_Sel=1, WE_PSW=1, but Z_Sel takes priority
        set_z_via_ztst(8'h00); // Z=1 via Z_Tst
        check_z(1, "ztst_priority_setup");
        
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'h020; // Z_Sel=1
        DI = 8'h01; // DO=1, Z_Tst=0, but Z_Sel=1 so Z=Z_Tst=0
        wait_clk();
        check_z(0, "ztst_priority");
        $display("PASS: ztst_priority");
        
        // Final check
        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Testbench timeout");
    end

endmodule
