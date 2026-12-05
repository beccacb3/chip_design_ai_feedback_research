`timescale 1ns/1ps

module tb_REQ_GRAY_BIT_MANAGEMENT;
    parameter dw = 8;
    
    // DUT signals
    reg clk, rst, clr, we, re;
    reg [dw:1] din;
    wire [dw:1] dout;
    wire full, empty;
    
    // Testbench control
    integer test_count = 0;
    
    // DUT instantiation
    fifo4 #(.dw(dw)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to apply reset
    task apply_reset;
        begin
            rst = 0;
            clr = 0;
            we = 0;
            re = 0;
            din = 0;
            @(negedge clk);
            rst = 1;
            @(negedge clk);
        end
    endtask
    
    // Task to apply clear
    task apply_clear;
        begin
            clr = 1;
            @(negedge clk);
            clr = 0;
            @(negedge clk);
        end
    endtask
    
    // Task to write data
    task write_data(input [dw:1] data);
        begin
            @(negedge clk);
            we = 1;
            din = data;
            @(negedge clk);
            we = 0;
            din = 0;
        end
    endtask
    
    // Task to read data
    task read_data;
        begin
            @(negedge clk);
            re = 1;
            @(negedge clk);
            re = 0;
        end
    endtask
    
    // Task to fill FIFO completely
    task fill_fifo;
        begin
            write_data(8'h11);
            write_data(8'h22);
            write_data(8'h33);
            write_data(8'h44);
        end
    endtask
    
    // Test 1: gray_bit_cleared_on_read
    task test_gray_bit_cleared_on_read;
        begin
            $display("  [TEST] gray_bit_cleared_on_read");
            apply_reset();
            
            // Fill FIFO to make it full (gb should be set)
            fill_fifo();
            
            // Verify full
            if (!full) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full after filling 4 entries");
            end
            
            // Read one entry - this should clear gb
            read_data();
            
            // After read, FIFO should not be full and not empty
            if (full) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after one read");
            end
            if (empty) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after one read from full state");
            end
            
            // Read remaining 3 entries to empty the FIFO
            read_data();
            read_data();
            read_data();
            
            // Verify empty
            if (!empty) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reading all entries");
            end
            
            // Write one entry and verify it's not full (gb was cleared)
            write_data(8'h55);
            if (full) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after writing one entry to empty FIFO");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: gray_bit_cleared_on_reset
    task test_gray_bit_cleared_on_reset;
        begin
            $display("  [TEST] gray_bit_cleared_on_reset");
            apply_reset();
            
            // Fill FIFO to make it full
            fill_fifo();
            
            // Verify full
            if (!full) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before reset");
            end
            
            // Apply reset
            apply_reset();
            
            // After reset, FIFO should be empty and not full
            if (!empty) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reset");
            end
            if (full) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after reset");
            end
            
            // Write one entry and verify it's not full (gb was cleared by reset)
            write_data(8'h66);
            if (full) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after writing to reset FIFO");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: gray_bit_cleared_on_clear
    task test_gray_bit_cleared_on_clear;
        begin
            $display("  [TEST] gray_bit_cleared_on_clear");
            apply_reset();
            
            // Fill FIFO to make it full
            fill_fifo();
            
            // Verify full
            if (!full) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before clear");
            end
            
            // Apply clear
            apply_clear();
            
            // After clear, FIFO should be empty and not full
            if (!empty) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after clear");
            end
            if (full) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after clear");
            end
            
            // Write one entry and verify it's not full (gb was cleared by clear)
            write_data(8'h77);
            if (full) begin
                $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after writing to cleared FIFO");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_GRAY_BIT_MANAGEMENT tests...");
        
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Wait for initial stabilization
        @(negedge clk);
        
        // Run tests
        test_gray_bit_cleared_on_read();
        test_gray_bit_cleared_on_reset();
        test_gray_bit_cleared_on_clear();
        
        // All tests passed
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Testbench timeout");
    end

endmodule
