module tb_REQ_AUTO_RELOAD_CONFIG;
    parameter BW = 8;
    parameter VW = BW-1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    logic i_clk = 0;
    logic i_rst = 1;
    logic i_ce = 0;
    logic i_wb_cyc = 0;
    logic i_wb_stb = 0;
    logic i_wb_we = 0;
    logic [BW-1:0] i_wb_data = 0;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;
    
    // Testbench control
    int test_count = 0;
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .VW(VW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Task: Perform Wishbone write
    task wb_write(input [BW-1:0] data);
        @(posedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        @(posedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        @(posedge i_clk);
    endtask
    
    // Task: Perform Wishbone read
    task wb_read(output [BW-1:0] data);
        @(posedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        data = o_wb_data;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        @(posedge i_clk);
    endtask
    
    // Task: Check auto_reload configuration
    task check_auto_reload(input logic expected_reload, input [BW-1:0] expected_value, input string test_name);
        logic [BW-1:0] read_data;
        wb_read(read_data);
        if (read_data[BW-1] !== expected_reload) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] %s: auto_reload mismatch. Expected %0d, got %0d", 
                   test_name, expected_reload, read_data[BW-1]);
        end
        if (RELOADABLE && expected_reload && (read_data[BW-2:0] !== expected_value[BW-2:0])) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] %s: reload value mismatch. Expected %0d, got %0d",
                   test_name, expected_value[BW-2:0], read_data[BW-2:0]);
        end
        if (!RELOADABLE && (read_data[BW-2:0] !== 0)) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] %s: reload value should be zero when RELOADABLE is disabled",
                   test_name);
        end
        test_count++;
    endtask
    
    // Task: Reset DUT
    task reset_dut();
        @(posedge i_clk);
        i_rst = 1;
        @(posedge i_clk);
        i_rst = 0;
        @(posedge i_clk);
    endtask
    
    // Test 1: reload_enabled_write (RELOADABLE=1)
    task test_reload_enabled_write();
        logic [BW-1:0] read_data;
        
        // Reset
        reset_dut();
        
        // Write with auto_reload=1 and non-zero value
        wb_write({1'b1, 7'h2A});  // auto_reload=1, value=0x2A
        
        // Check configuration
        check_auto_reload(1'b1, 8'h2A, "reload_enabled_write");
        
        // Write with auto_reload=1 and zero value
        wb_write({1'b1, 7'h00});  // auto_reload=1, value=0
        
        // Check that reload value is zero (spec: only non-zero values are captured)
        check_auto_reload(1'b1, 8'h00, "reload_enabled_write_zero_value");
        
        // Write with auto_reload=0
        wb_write({1'b0, 7'h3C});  // auto_reload=0, value=0x3C
        
        // Check that auto_reload is disabled
        check_auto_reload(1'b0, 8'h3C, "reload_enabled_write_disable");
        
        // Write with auto_reload=1 and non-zero value again
        wb_write({1'b1, 7'h55});  // auto_reload=1, value=0x55
        
        // Check new reload value
        check_auto_reload(1'b1, 8'h55, "reload_enabled_write_update");
        
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG] reload_enabled_write test completed");
    endtask
    
    // Test 2: reload_disabled_write (RELOADABLE=0)
    task test_reload_disabled_write();
        logic [BW-1:0] read_data;
        
        // Reset
        reset_dut();
        
        // Write with auto_reload=1 (should be ignored)
        wb_write({1'b1, 7'h2A});
        
        // Check that auto_reload is disabled and reload value is zero
        check_auto_reload(1'b0, 8'h00, "reload_disabled_write");
        
        // Write with auto_reload=0
        wb_write({1'b0, 7'h3C});
        
        // Check again
        check_auto_reload(1'b0, 8'h00, "reload_disabled_write_again");
        
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG] reload_disabled_write test completed");
    endtask
    
    // Main test flow
    initial begin
        // Wait for reset to settle
        @(posedge i_clk);
        i_rst = 0;
        @(posedge i_clk);
        
        if (RELOADABLE) begin
            test_reload_enabled_write();
        end else begin
            test_reload_disabled_write();
        end
        
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Test timeout");
    end
    
endmodule
