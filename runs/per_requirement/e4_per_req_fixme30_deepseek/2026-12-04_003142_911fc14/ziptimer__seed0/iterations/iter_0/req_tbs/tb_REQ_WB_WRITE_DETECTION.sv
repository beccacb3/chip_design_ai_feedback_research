`timescale 1ns/1ps

module tb_REQ_WB_WRITE_DETECTION;
    parameter BW = 32;
    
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
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(1)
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
    
    // Task to perform a write operation
    task do_write(input [BW-1:0] data);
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
    
    // Task to perform a read operation
    task do_read(output [BW-1:0] data);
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
    
    // Task to check write detection with all signals asserted
    task check_wb_write_asserted;
        reg [BW-1:0] read_data;
        begin
            // Reset the timer
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Enable timer
            i_ce = 1;
            
            // Write a value with auto-reload enabled (MSB set)
            do_write(32'h8000_0005);
            
            // Read back the value to verify write was detected
            do_read(read_data);
            
            // Check that the value was written (timer should be running and value set)
            if (read_data !== 32'h8000_0005) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write with all signals asserted not detected - read data = %h, expected %h", read_data, 32'h8000_0005);
            end
            
            // Check that timer is running (value should decrement)
            @(negedge i_clk);
            @(negedge i_clk);
            do_read(read_data);
            if (read_data !== 32'h8000_0004) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Timer not running after write - read data = %h, expected %h", read_data, 32'h8000_0004);
            end
            
            test_count = test_count + 1;
            $display("PASS: [REQ_WB_WRITE_DETECTION] wb_write_asserted scenario");
        end
    endtask
    
    // Task to check write detection with signals deasserted
    task check_wb_write_deasserted;
        reg [BW-1:0] read_data;
        reg [BW-1:0] expected_value;
        begin
            // Reset the timer
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Enable timer
            i_ce = 1;
            
            // Write initial value
            do_write(32'h0000_000A);
            
            // Read back to verify
            do_read(read_data);
            if (read_data !== 32'h0000_000A) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Initial write failed - read data = %h, expected %h", read_data, 32'h0000_000A);
            end
            
            // Wait for timer to decrement
            @(negedge i_clk);
            @(negedge i_clk);
            
            // Attempt write with cyc=0, stb=1, we=1 (should NOT be detected)
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h0000_00FF;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Read back - should still be decrementing from 0xA
            do_read(read_data);
            expected_value = 32'h0000_0008; // 0xA - 2 cycles
            if (read_data !== expected_value) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write detected with cyc=0 - read data = %h, expected %h", read_data, expected_value);
            end
            
            // Attempt write with cyc=1, stb=0, we=1 (should NOT be detected)
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 0;
            i_wb_we = 1;
            i_wb_data = 32'h0000_00EE;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Read back - should still be decrementing
            do_read(read_data);
            expected_value = 32'h0000_0006; // 0xA - 4 cycles
            if (read_data !== expected_value) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write detected with stb=0 - read data = %h, expected %h", read_data, expected_value);
            end
            
            // Attempt write with cyc=1, stb=1, we=0 (should NOT be detected)
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            i_wb_data = 32'h0000_00DD;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_data = 0;
            
            // Read back - should still be decrementing
            do_read(read_data);
            expected_value = 32'h0000_0004; // 0xA - 6 cycles
            if (read_data !== expected_value) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write detected with we=0 - read data = %h, expected %h", read_data, expected_value);
            end
            
            test_count = test_count + 1;
            $display("PASS: [REQ_WB_WRITE_DETECTION] wb_write_deasserted scenario");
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
        
        // Wait for reset
        #20;
        i_rst = 0;
        #10;
        
        // Run test scenarios
        check_wb_write_asserted();
        check_wb_write_deasserted();
        
        // All tests passed
        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Test timeout");
    end

endmodule
