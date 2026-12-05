`timescale 1ns/1ps

module tb_REQ_WB_READ_DATA;
    parameter BW = 8;
    parameter VW = BW - 1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    reg i_clk, i_rst, i_ce;
    reg i_wb_cyc, i_wb_stb, i_wb_we;
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack, o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    integer errors = 0;
    reg [BW-1:0] expected_value;
    reg expected_auto_reload;
    
    // Clock generation
    initial i_clk = 0;
    always #5 i_clk = ~i_clk;
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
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
    task wb_read(output [BW-1:0] read_data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            read_data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check read data
    task check_read_data(input [BW-1:0] actual, input [BW-1:0] expected_val, input expected_ar);
        reg [BW-1:0] expected_data;
        begin
            expected_data = {expected_ar, expected_val[BW-2:0]};
            if (actual !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Read data mismatch. Expected %h, got %h", expected_data, actual);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        expected_value = 0;
        expected_auto_reload = 0;
        
        // Reset
        #20;
        i_rst = 0;
        #20;
        
        // Test 1: read_zero_timer
        // Write 0 to timer (auto_reload disabled)
        wb_write(8'h00);
        expected_value = 8'h00;
        expected_auto_reload = 0;
        
        // Read and check
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_zero_timer");
        
        // Test 2: read_nonzero_timer
        // Write 0x55 to timer (auto_reload disabled)
        wb_write(8'h55);
        expected_value = 8'h55;
        expected_auto_reload = 0;
        
        // Read and check
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_nonzero_timer");
        
        // Test 3: read_auto_reload_enabled
        // Write with auto_reload enabled (MSB = 1)
        wb_write(8'hA5); // 1010_0101, auto_reload=1, value=0x25
        expected_value = 8'h25;
        expected_auto_reload = 1;
        
        // Read and check
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_auto_reload_enabled");
        
        // Test 4: read_auto_reload_disabled
        // Write with auto_reload disabled (MSB = 0)
        wb_write(8'h3C); // 0011_1100, auto_reload=0, value=0x3C
        expected_value = 8'h3C;
        expected_auto_reload = 0;
        
        // Read and check
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_auto_reload_disabled");
        
        // Test with timer running and decrementing
        // Start timer with value 0x05, auto_reload disabled
        wb_write(8'h05);
        expected_value = 8'h05;
        expected_auto_reload = 0;
        
        // Enable clock enable and let timer run
        i_ce = 1;
        #20; // 2 clock cycles
        i_ce = 0;
        
        // Read current value (should be 0x03 after 2 decrements)
        expected_value = 8'h03;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_decremented_timer");
        
        // Test with auto_reload enabled and timer running
        wb_write(8'h85); // auto_reload=1, value=0x05
        expected_value = 8'h05;
        expected_auto_reload = 1;
        
        // Enable clock enable and let timer run to zero
        i_ce = 1;
        #60; // 6 clock cycles to reach zero and reload
        i_ce = 0;
        
        // Read current value (should be 0x05 after reload)
        expected_value = 8'h05;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_after_reload");
        
        // Test with timer at zero
        wb_write(8'h00);
        expected_value = 8'h00;
        expected_auto_reload = 0;
        
        // Read and check
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_zero_after_write");
        
        // Test with maximum value
        wb_write(8'h7F); // auto_reload=0, value=0x7F
        expected_value = 8'h7F;
        expected_auto_reload = 0;
        
        // Read and check
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_max_value");
        
        // Test with auto_reload enabled and maximum value
        wb_write(8'hFF); // auto_reload=1, value=0x7F
        expected_value = 8'h7F;
        expected_auto_reload = 1;
        
        // Read and check
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_max_value_auto_reload");
        
        // Test with timer running and auto_reload disabled, reading during countdown
        wb_write(8'h0A); // auto_reload=0, value=0x0A
        expected_value = 8'h0A;
        expected_auto_reload = 0;
        
        // Enable clock enable and let timer run for 3 cycles
        i_ce = 1;
        #30; // 3 clock cycles
        i_ce = 0;
        
        // Read current value (should be 0x07 after 3 decrements)
        expected_value = 8'h07;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_during_countdown");
        
        // Test with timer running and auto_reload enabled, reading during countdown
        wb_write(8'h8A); // auto_reload=1, value=0x0A
        expected_value = 8'h0A;
        expected_auto_reload = 1;
        
        // Enable clock enable and let timer run for 3 cycles
        i_ce = 1;
        #30; // 3 clock cycles
        i_ce = 0;
        
        // Read current value (should be 0x07 after 3 decrements)
        expected_value = 8'h07;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_during_countdown_auto_reload");
        
        // Test with timer reaching zero and auto_reload disabled
        wb_write(8'h02); // auto_reload=0, value=0x02
        expected_value = 8'h02;
        expected_auto_reload = 0;
        
        // Enable clock enable and let timer run to zero
        i_ce = 1;
        #30; // 3 clock cycles to reach zero
        i_ce = 0;
        
        // Read current value (should be 0x00 at zero)
        expected_value = 8'h00;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_at_zero_no_reload");
        
        // Test with timer reaching zero and auto_reload enabled
        wb_write(8'h82); // auto_reload=1, value=0x02
        expected_value = 8'h02;
        expected_auto_reload = 1;
        
        // Enable clock enable and let timer run past zero
        i_ce = 1;
        #40; // 4 clock cycles to reach zero and reload
        i_ce = 0;
        
        // Read current value (should be 0x02 after reload)
        expected_value = 8'h02;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_after_reload_cycle");
        
        // Test with reset
        i_rst = 1;
        #20;
        i_rst = 0;
        #20;
        
        // After reset, read should show 0
        expected_value = 8'h00;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_after_reset");
        
        // All tests passed
        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end
    
endmodule
