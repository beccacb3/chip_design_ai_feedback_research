module tb_REQ_WB_READ_DATA;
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
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_zero_timer: expected %h, got %h", expected_data, read_data);
        end
        
        // Test 2: read_nonzero_timer
        // Write 0x55 to timer (auto-reload disabled)
        wb_write(8'h55);
        // Read back and verify
        wb_read(read_data);
        expected_data = 8'h55; // auto_reload=0, value=0x55
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_nonzero_timer: expected %h, got %h", expected_data, read_data);
        end
        
        // Test 3: read_auto_reload_enabled
        // Write with auto-reload enabled (MSB=1)
        test_value = 8'hA5; // 0xA5 = 1010_0101, MSB=1
        wb_write(test_value);
        // Read back and verify
        wb_read(read_data);
        expected_data = test_value; // auto_reload=1, value=0x25
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_enabled: expected %h, got %h", expected_data, read_data);
        end
        
        // Test 4: read_auto_reload_disabled
        // Write with auto-reload disabled (MSB=0)
        test_value = 8'h25; // 0x25 = 0010_0101, MSB=0
        wb_write(test_value);
        // Read back and verify
        wb_read(read_data);
        expected_data = test_value; // auto_reload=0, value=0x25
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_disabled: expected %h, got %h", expected_data, read_data);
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
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_after_countdown: expected %h, got %h", expected_data, read_data);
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
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_after_reload: expected %h, got %h", expected_data, read_data);
        end
        
        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end
    
    // Monitor for unexpected failures
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WB_READ_DATA] Test timeout");
    end
    
endmodule
