`timescale 1ns/1ps

module tb_REQ_WB_READ_DATA;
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
    logic [BW-1:0] expected_value;
    logic expected_auto_reload;
    logic [BW-1:0] read_data;
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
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
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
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
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check read data
    task check_read_data(input [BW-1:0] expected_value, input expected_auto_reload, input string test_name);
        logic [BW-1:0] expected_data;
        logic [BW-1:0] actual_data;
        begin
            wb_read(actual_data);
            // Construct expected data: MSB = auto_reload, lower bits = timer value
            expected_data = {expected_auto_reload, expected_value[BW-2:0]};
            if (actual_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] %s - Expected 0x%0h, got 0x%0h", test_name, expected_data, actual_data);
            end
        end
    endtask
    
    // Task to run timer for specified number of clock cycles
    task run_timer(input int cycles);
        begin
            i_ce = 1;
            repeat(cycles) @(negedge i_clk);
            i_ce = 0;
        end
    endtask
    
    // Test sequence
    initial begin
        // Reset sequence
        i_rst = 1;
        repeat(2) @(negedge i_clk);
        i_rst = 0;
        @(negedge i_clk);
        
        // Test 1: read_zero_timer - Timer at zero after reset
        expected_value = 0;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_zero_timer");
        
        // Test 2: read_nonzero_timer - Load timer with non-zero value and read
        // Write to load timer value (without auto_reload bit)
        wb_write(8'h2A); // Load value 0x2A
        @(negedge i_clk);
        expected_value = 8'h2A;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_nonzero_timer");
        
        // Test 3: read_auto_reload_enabled - Enable auto_reload and read
        // Write with MSB set to enable auto_reload
        wb_write(8'h8A); // MSB=1 (auto_reload), value=0x0A
        @(negedge i_clk);
        expected_value = 8'h0A;
        expected_auto_reload = 1;
        check_read_data(expected_value, expected_auto_reload, "read_auto_reload_enabled");
        
        // Test 4: read_auto_reload_disabled - Disable auto_reload and read
        // Write with MSB clear to disable auto_reload
        wb_write(8'h15); // MSB=0 (no auto_reload), value=0x15
        @(negedge i_clk);
        expected_value = 8'h15;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_auto_reload_disabled");
        
        // Test 5: Verify timer decrements and read reflects current value
        // Load value 0x03 with i_ce=0
        wb_write(8'h03);
        @(negedge i_clk);
        // Run timer for exactly 2 cycles
        run_timer(2);
        // After 2 decrements: 0x03 -> 0x02 -> 0x01
        expected_value = 8'h01;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_decremented_timer");
        
        // Test 6: Verify zero padding for smaller timer values
        // Load value 0x01 with auto_reload
        wb_write(8'h81); // MSB=1, value=0x01
        @(negedge i_clk);
        expected_value = 8'h01;
        expected_auto_reload = 1;
        check_read_data(expected_value, expected_auto_reload, "read_small_value_with_auto_reload");
        
        // Test 7: Verify maximum timer value
        wb_write(8'h7F); // MSB=0, value=0x7F (max for 7-bit timer)
        @(negedge i_clk);
        expected_value = 8'h7F;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_max_timer_value");
        
        // Test 8: Verify timer value after reaching zero
        wb_write(8'h01); // Load 1 with i_ce=0
        @(negedge i_clk);
        // Run timer for exactly 1 cycle to reach zero
        run_timer(1);
        expected_value = 8'h00;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_zero_after_countdown");
        
        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end
    
    // Watchdog timeout
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WB_READ_DATA] Testbench timeout");
    end

endmodule
