`timescale 1ns/1ps

module tb_REQ_WISHBONE_READ;
    // DUT signals
    reg i_clk = 0;
    reg i_ppd = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [31:0] i_wb_data = 32'h0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [31:0] o_wb_data;
    
    // DUT instantiation
    rtcdate dut (
        .i_clk(i_clk),
        .i_ppd(i_ppd),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data)
    );
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Test variables
    integer test_count = 0;
    reg [31:0] expected_data;
    
    // Task to perform Wishbone write
    task wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Write acknowledge not asserted");
            end
            // Deassert signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 32'h0;
            // Wait for write to settle
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Task to perform Wishbone read and check
    task wb_read_check(input [31:0] expected);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check acknowledge
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read acknowledge not asserted");
            end
            
            // Check data
            if (o_wb_data !== expected) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch. Expected %h, got %h", expected, o_wb_data);
            end
            
            // Deassert signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            // Wait for bus to settle
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Task to pack date into Wishbone format
    function [31:0] pack_date(input [11:0] year, input [3:0] month, input [4:0] day);
        begin
            pack_date = {2'h0, year, 3'h0, month, 2'h0, day};
        end
    endfunction
    
    // Test 1: Basic read operation
    task test_read_operation();
        reg [31:0] write_data;
        begin
            // Write known date: year=2024, month=3, day=15
            write_data = pack_date(12'd2024, 4'd3, 5'd15);
            wb_write(write_data);
            
            // Read back and verify
            expected_data = write_data;
            wb_read_check(expected_data);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: Acknowledge asserted for read
    task test_ack_asserted();
        reg [31:0] write_data;
        begin
            // Write another date: year=2023, month=12, day=31
            write_data = pack_date(12'd2023, 4'd12, 5'd31);
            wb_write(write_data);
            
            // Read and verify acknowledge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Acknowledge not asserted during read");
            end
            
            // Verify data
            if (o_wb_data !== write_data) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Data mismatch in ack test");
            end
            
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: Stall signal always deasserted
    task test_no_stall();
        begin
            // Check stall during idle
            @(negedge i_clk);
            if (o_wb_stall !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall not deasserted during idle");
            end
            
            // Check stall during read
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_stall !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall not deasserted during read");
            end
            
            // Check stall during write
            i_wb_we = 1;
            i_wb_data = pack_date(12'd2024, 4'd3, 5'd15);
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_stall !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall not deasserted during write");
            end
            
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 32'h0;
            @(posedge i_clk);
            @(negedge i_clk);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: Read after pulse-per-day increment
    task test_read_after_ppd();
        reg [31:0] write_data;
        reg [31:0] expected_after_ppd;
        begin
            // Write date: year=2024, month=2, day=28 (leap year)
            write_data = pack_date(12'd2024, 4'd2, 5'd28);
            wb_write(write_data);
            
            // Pulse ppd
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Read and verify date incremented to Feb 29
            expected_after_ppd = pack_date(12'd2024, 4'd2, 5'd29);
            wb_read_check(expected_after_ppd);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Read with different date values
    task test_read_various_dates();
        reg [31:0] write_data;
        begin
            // Test minimum valid values
            write_data = pack_date(12'd0, 4'd1, 5'd1);
            wb_write(write_data);
            wb_read_check(write_data);
            
            // Test maximum valid values
            write_data = pack_date(12'd4095, 4'd12, 5'd31);
            wb_write(write_data);
            wb_read_check(write_data);
            
            // Test boundary values
            write_data = pack_date(12'd2047, 4'd8, 5'd15);
            wb_write(write_data);
            wb_read_check(write_data);
            
            test_count = test_count + 3;
        end
    endtask
    
    // Test 6: Read without valid cycle/strobe
    task test_read_no_cycle();
        reg [31:0] write_data;
        begin
            // Write known date
            write_data = pack_date(12'd2024, 4'd3, 5'd15);
            wb_write(write_data);
            
            // Read without cyc/stb
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Acknowledge should not be asserted
            if (o_wb_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Acknowledge asserted without valid cycle");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        @(negedge i_clk);
        
        // Run tests
        test_read_operation();
        test_ack_asserted();
        test_no_stall();
        test_read_after_ppd();
        test_read_various_dates();
        test_read_no_cycle();
        
        // All tests passed
        $display("PASS: [REQ_WISHBONE_READ]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        $fatal(1, "FAIL: [REQ_WISHBONE_READ] Test timeout");
    end

endmodule
