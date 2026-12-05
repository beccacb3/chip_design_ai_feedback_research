`timescale 1ns/1ps

// ===== Requirement Group: REQ_AUTO_RELOAD_CONFIG =====
module tb_REQ_AUTO_RELOAD_CONFIG;
    reg __req_done = 1'b0;
    parameter BW = 8;
    parameter VW = BW-1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    reg i_clk = 0;
    reg i_rst = 1;
    reg i_ce = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [BW-1:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    integer test_count = 0;
    reg [BW-1:0] expected_reload;
    reg expected_auto_reload;
    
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
    
    // Task to perform Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Write operation did not get acknowledged"); end
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task to perform Wishbone read
    task wb_read(output [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Read operation did not get acknowledged"); end
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task to check auto_reload configuration
    task check_auto_reload_config(input [BW-1:0] written_data, input [BW-1:0] expected_reload_val, input expected_auto_reload_val);
        reg [BW-1:0] read_data;
        begin
            // Perform write
            wb_write(written_data);
            
            // Read back and check
            wb_read(read_data);
            
            // Check auto_reload flag (MSB)
            if (read_data[BW-1] !== expected_auto_reload_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag mismatch. Expected %0d, got %0d", 
                       expected_auto_reload_val, read_data[BW-1]); end
            end
            
            // Check reload value (lower bits)
            if (read_data[BW-2:0] !== expected_reload_val[BW-2:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Reload value mismatch. Expected %0d, got %0d", 
                       expected_reload_val[BW-2:0], read_data[BW-2:0]); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test scenario: reload_enabled_write
    task test_reload_enabled_write();
        begin
            $display("Testing reload_enabled_write scenario...");
            
            // Test 1: Write with auto-reload enabled and non-zero timer value
            // MSB=1 (auto-reload enabled), lower bits = 0x2A (non-zero)
            check_auto_reload_config(8'hAA, 8'h2A, 1'b1);
            
            // Test 2: Write with auto-reload enabled and zero timer value
            // MSB=1, lower bits = 0x00 (zero)
            check_auto_reload_config(8'h80, 8'h00, 1'b1);
            
            // Test 3: Write with auto-reload enabled and max timer value
            // MSB=1, lower bits = 0x7F (max)
            check_auto_reload_config(8'hFF, 8'h7F, 1'b1);
            
            // Test 4: Write with auto-reload disabled but non-zero value
            // MSB=0, lower bits = 0x3C
            check_auto_reload_config(8'h3C, 8'h3C, 1'b0);
            
            // Test 5: Write with auto-reload disabled and zero value
            // MSB=0, lower bits = 0x00
            check_auto_reload_config(8'h00, 8'h00, 1'b0);
            
            // Test 6: Write with auto-reload enabled, then disabled
            // First enable with value
            check_auto_reload_config(8'hA5, 8'h25, 1'b1);
            // Then disable with different value
            check_auto_reload_config(8'h4A, 8'h4A, 1'b0);
            
            // Test 7: Write with auto-reload enabled, then enabled again with different value
            check_auto_reload_config(8'hB3, 8'h33, 1'b1);
            check_auto_reload_config(8'hC6, 8'h46, 1'b1);
        end
    endtask
    
    // Test scenario: reload_disabled_write (RELOADABLE=0)
    task test_reload_disabled_write();
        begin
            $display("Testing reload_disabled_write scenario...");
            
            // Test 1: Write with MSB=1 (would enable auto-reload if RELOADABLE=1)
            // But since RELOADABLE=0, auto-reload should be permanently disabled
            check_auto_reload_config(8'hA5, 8'h00, 1'b0);
            
            // Test 2: Write with MSB=0
            check_auto_reload_config(8'h3C, 8'h00, 1'b0);
            
            // Test 3: Write with all ones
            check_auto_reload_config(8'hFF, 8'h00, 1'b0);
            
            // Test 4: Write with all zeros
            check_auto_reload_config(8'h00, 8'h00, 1'b0);
        end
    endtask
    
    // Initial reset sequence
    task reset_dut();
        begin
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Reset DUT
        reset_dut();
        
        // Run tests based on RELOADABLE parameter
        if (RELOADABLE == 1) begin
            test_reload_enabled_write();
        end else begin
            test_reload_disabled_write();
        end
        
        // Check stall signal is always 0
        if (o_wb_stall !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Stall signal should always be 0"); end
        end
        
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Watchdog timeout
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WB_READ_DATA =====
module tb_REQ_WB_READ_DATA;
    reg __req_done = 1'b0;
    parameter BW = 8;
    parameter VW = BW - 1;
    parameter RELOADABLE = 1;
    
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
    
    // DUT instantiation
    ziptimer #(.BW(BW), .VW(VW), .RELOADABLE(RELOADABLE)) dut (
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
    
    // Task to perform Wishbone write
    task wb_write(input [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        @(posedge i_clk);
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
    endtask
    
    // Task to perform Wishbone read
    task wb_read(output [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc = 0;
        i_wb_stb = 0;
    endtask
    
    // Task to wait for interrupt
    task wait_for_interrupt();
        wait(o_int == 1);
        @(negedge i_clk);
    endtask
    
    // Test variables
    logic [BW-1:0] read_data;
    logic [BW-1:0] expected_data;
    logic [BW-1:0] test_value;
    
    // Main test sequence
    initial begin
        // Reset sequence
        @(negedge i_clk);
        i_rst = 1;
        @(negedge i_clk);
        i_rst = 0;
        @(negedge i_clk);
        
        // Test 1: read_zero_timer
        // Write 0 to timer (auto-reload disabled)
        wb_write(8'h00);
        // Read back and verify
        wb_read(read_data);
        expected_data = 8'h00; // auto_reload=0, value=0
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_zero_timer: expected %h, got %h", expected_data, read_data); end
        end
        
        // Test 2: read_nonzero_timer
        // Write 0x55 to timer (auto-reload disabled)
        wb_write(8'h55);
        // Read back and verify
        wb_read(read_data);
        expected_data = 8'h55; // auto_reload=0, value=0x55
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_nonzero_timer: expected %h, got %h", expected_data, read_data); end
        end
        
        // Test 3: read_auto_reload_enabled
        // Write with auto-reload enabled (MSB=1)
        test_value = 8'hA5; // 0xA5 = 1010_0101, MSB=1
        wb_write(test_value);
        // Read back and verify
        wb_read(read_data);
        expected_data = test_value; // auto_reload=1, value=0x25
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_enabled: expected %h, got %h", expected_data, read_data); end
        end
        
        // Test 4: read_auto_reload_disabled
        // Write with auto-reload disabled (MSB=0)
        test_value = 8'h25; // 0x25 = 0010_0101, MSB=0
        wb_write(test_value);
        // Read back and verify
        wb_read(read_data);
        expected_data = test_value; // auto_reload=0, value=0x25
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_disabled: expected %h, got %h", expected_data, read_data); end
        end
        
        // Additional test: verify timer value changes after counting
        // Write 0x03 (auto-reload disabled)
        wb_write(8'h03);
        // Enable counting
        i_ce = 1;
        // Wait 2 clock cycles for countdown
        repeat(2) @(negedge i_clk);
        i_ce = 0;
        // Read back and verify countdown occurred
        wb_read(read_data);
        expected_data = 8'h01; // Counted down from 3 to 1
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_after_countdown: expected %h, got %h", expected_data, read_data); end
        end
        
        // Test auto-reload with countdown
        // Write 0x82 (auto-reload enabled, value=2)
        wb_write(8'h82);
        // Enable counting
        i_ce = 1;
        // Wait for interrupt (counts down to 0)
        wait_for_interrupt();
        i_ce = 0;
        // Read back - should show reloaded value
        wb_read(read_data);
        expected_data = 8'h82; // auto_reload=1, value=2 (reloaded)
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_after_reload: expected %h, got %h", expected_data, read_data); end
        end
        
        $display("PASS: [REQ_WB_READ_DATA]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected failures
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Test timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module ziptimer_combined_tb;
    tb_REQ_AUTO_RELOAD_CONFIG u_REQ_AUTO_RELOAD_CONFIG();
    tb_REQ_WB_READ_DATA u_REQ_WB_READ_DATA();

    initial begin
        wait (u_REQ_AUTO_RELOAD_CONFIG.__req_done && u_REQ_WB_READ_DATA.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
