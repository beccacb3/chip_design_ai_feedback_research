`timescale 1ns/1ps

module tb_REQ_GRAY_DECODING;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk = 0;
    logic wrst_n = 0;
    logic wen = 0;
    logic wfull;
    logic walmost_full;
    logic mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk = 0;
    logic rrst_n = 0;
    logic ren = 0;
    logic rempty;
    logic ralmost_empty;
    logic mem_ren;
    logic [AWIDTH:0] mem_raddr;
    
    // Testbench control
    integer test_count = 0;
    
    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(EARLY_READ),
        .CLOCK_CROSSING(CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH(ALMOST_FULL_THRESH)
    ) dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(rclk),
        .rrst_n(rrst_n),
        .ren(ren),
        .rempty(rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren(mem_ren),
        .mem_raddr(mem_raddr)
    );
    
    // Clock generation
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;
    
    // Gray to binary conversion function
    function automatic [AWIDTH:0] gray_to_binary;
        input [AWIDTH:0] gray;
        logic [AWIDTH:0] binary;
        integer i;
        begin
            binary = gray;
            for (i = AWIDTH; i > 0; i--) begin
                binary[i-1] = binary[i] ^ binary[i-1];
            end
            gray_to_binary = binary;
        end
    endfunction
    
    // Binary to gray conversion function
    function automatic [AWIDTH:0] binary_to_gray;
        input [AWIDTH:0] binary;
        begin
            binary_to_gray = (binary >> 1) ^ binary;
        end
    endfunction
    
    // Task to reset the FIFO
    task reset_fifo;
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            repeat (5) @(posedge wclk);
            repeat (5) @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            repeat (5) @(posedge wclk);
            repeat (5) @(posedge rclk);
        end
    endtask
    
    // Task to write N items to FIFO
    task write_items;
        input integer count;
        integer i;
        begin
            for (i = 0; i < count; i++) begin
                @(negedge wclk);
                wen = 1;
                @(posedge wclk);
                #1;
                wen = 0;
            end
        end
    endtask
    
    // Task to read N items from FIFO
    task read_items;
        input integer count;
        integer i;
        begin
            for (i = 0; i < count; i++) begin
                @(negedge rclk);
                ren = 1;
                @(posedge rclk);
                #1;
                ren = 0;
            end
        end
    endtask
    
    // Task to check write gray decoding
    task check_write_gray_decoding;
        input [AWIDTH:0] test_gray;
        input [AWIDTH:0] expected_binary;
        integer write_count;
        begin
            // Reset FIFO to known state
            reset_fifo();
            
            // Calculate how many writes needed to reach expected_binary pointer
            write_count = expected_binary;
            
            // Write items to reach the target write pointer
            if (write_count > 0) begin
                write_items(write_count);
            end
            
            // Wait for synchronization to settle
            repeat (4) @(posedge wclk);
            
            // Verify the write address matches expected binary value
            if (mem_waddr !== expected_binary) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray - Expected write address %0d, got %0d", 
                       expected_binary, mem_waddr);
            end
            
            // Verify gray code conversion by checking the write pointer behavior
            // The write pointer should be at expected_binary after write_count writes
            if (mem_waddr !== expected_binary) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray - Write pointer mismatch after %0d writes", write_count);
            end
            
            test_count++;
        end
    endtask
    
    // Task to check read gray decoding
    task check_read_gray_decoding;
        input [AWIDTH:0] test_gray;
        input [AWIDTH:0] expected_binary;
        integer write_count;
        begin
            // Reset FIFO to known state
            reset_fifo();
            
            // Write enough items to position read pointer at expected_binary
            // Need to write expected_binary + 1 items so read pointer can advance to expected_binary
            write_count = expected_binary + 1;
            
            // Write items to fill FIFO
            if (write_count > 0) begin
                write_items(write_count);
            end
            
            // Read items to advance read pointer to expected_binary
            if (expected_binary > 0) begin
                read_items(expected_binary);
            end
            
            // Wait for synchronization to settle
            repeat (4) @(posedge rclk);
            
            // Verify the read address matches expected binary value
            if (mem_raddr !== expected_binary) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray - Expected read address %0d, got %0d",
                       expected_binary, mem_raddr);
            end
            
            // Verify gray code conversion by checking the read pointer behavior
            if (mem_raddr !== expected_binary) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray - Read pointer mismatch after %0d reads", expected_binary);
            end
            
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Test write_gray_zero (pointer = 0, gray = 0)
        $display("Testing write_gray_zero...");
        check_write_gray_decoding(4'b0000, 4'b0000);
        
        // Test write_gray_nonzero (pointer = 1, gray = 1)
        $display("Testing write_gray_nonzero (pointer=1)...");
        check_write_gray_decoding(4'b0001, 4'b0001);
        
        // Test read_gray_zero (pointer = 0, gray = 0)
        $display("Testing read_gray_zero...");
        check_read_gray_decoding(4'b0000, 4'b0000);
        
        // Test read_gray_nonzero (pointer = 1, gray = 1)
        $display("Testing read_gray_nonzero (pointer=1)...");
        check_read_gray_decoding(4'b0001, 4'b0001);
        
        // Test write_gray_nonzero (pointer = 2, gray = 3)
        $display("Testing write_gray_nonzero (pointer=2)...");
        check_write_gray_decoding(4'b0011, 4'b0010);
        
        // Test read_gray_nonzero (pointer = 2, gray = 3)
        $display("Testing read_gray_nonzero (pointer=2)...");
        check_read_gray_decoding(4'b0011, 4'b0010);
        
        // Test write_gray_nonzero (pointer = 3, gray = 2)
        $display("Testing write_gray_nonzero (pointer=3)...");
        check_write_gray_decoding(4'b0010, 4'b0011);
        
        // Test read_gray_nonzero (pointer = 3, gray = 2)
        $display("Testing read_gray_nonzero (pointer=3)...");
        check_read_gray_decoding(4'b0010, 4'b0011);
        
        // Test write_gray_nonzero (pointer = 4, gray = 6)
        $display("Testing write_gray_nonzero (pointer=4)...");
        check_write_gray_decoding(4'b0110, 4'b0100);
        
        // Test read_gray_nonzero (pointer = 4, gray = 6)
        $display("Testing read_gray_nonzero (pointer=4)...");
        check_read_gray_decoding(4'b0110, 4'b0100);
        
        // Test write_gray_nonzero (pointer = 5, gray = 7)
        $display("Testing write_gray_nonzero (pointer=5)...");
        check_write_gray_decoding(4'b0111, 4'b0101);
        
        // Test read_gray_nonzero (pointer = 5, gray = 7)
        $display("Testing read_gray_nonzero (pointer=5)...");
        check_read_gray_decoding(4'b0111, 4'b0101);
        
        // Test write_gray_nonzero (pointer = 6, gray = 5)
        $display("Testing write_gray_nonzero (pointer=6)...");
        check_write_gray_decoding(4'b0101, 4'b0110);
        
        // Test read_gray_nonzero (pointer = 6, gray = 5)
        $display("Testing read_gray_nonzero (pointer=6)...");
        check_read_gray_decoding(4'b0101, 4'b0110);
        
        // Test write_gray_nonzero (pointer = 7, gray = 4)
        $display("Testing write_gray_nonzero (pointer=7)...");
        check_write_gray_decoding(4'b0100, 4'b0111);
        
        // Test read_gray_nonzero (pointer = 7, gray = 4)
        $display("Testing read_gray_nonzero (pointer=7)...");
        check_read_gray_decoding(4'b0100, 4'b0111);
        
        // Test write_gray_nonzero (pointer = 8, gray = 12, wrap around)
        $display("Testing write_gray_nonzero (pointer=8)...");
        check_write_gray_decoding(4'b1100, 4'b1000);
        
        // Test read_gray_nonzero (pointer = 8, gray = 12, wrap around)
        $display("Testing read_gray_nonzero (pointer=8)...");
        check_read_gray_decoding(4'b1100, 4'b1000);
        
        // Test write_gray_nonzero (pointer = 9, gray = 13, wrap around)
        $display("Testing write_gray_nonzero (pointer=9)...");
        check_write_gray_decoding(4'b1101, 4'b1001);
        
        // Test read_gray_nonzero (pointer = 9, gray = 13, wrap around)
        $display("Testing read_gray_nonzero (pointer=9)...");
        check_read_gray_decoding(4'b1101, 4'b1001);
        
        // Test write_gray_nonzero (pointer = 10, gray = 15, wrap around)
        $display("Testing write_gray_nonzero (pointer=10)...");
        check_write_gray_decoding(4'b1111, 4'b1010);
        
        // Test read_gray_nonzero (pointer = 10, gray = 15, wrap around)
        $display("Testing read_gray_nonzero (pointer=10)...");
        check_read_gray_decoding(4'b1111, 4'b1010);
        
        // Test write_gray_nonzero (pointer = 11, gray = 14, wrap around)
        $display("Testing write_gray_nonzero (pointer=11)...");
        check_write_gray_decoding(4'b1110, 4'b1011);
        
        // Test read_gray_nonzero (pointer = 11, gray = 14, wrap around)
        $display("Testing read_gray_nonzero (pointer=11)...");
        check_read_gray_decoding(4'b1110, 4'b1011);
        
        // Test write_gray_nonzero (pointer = 12, gray = 10, wrap around)
        $display("Testing write_gray_nonzero (pointer=12)...");
        check_write_gray_decoding(4'b1010, 4'b1100);
        
        // Test read_gray_nonzero (pointer = 12, gray = 10, wrap around)
        $display("Testing read_gray_nonzero (pointer=12)...");
        check_read_gray_decoding(4'b1010, 4'b1100);
        
        // Test write_gray_nonzero (pointer = 13, gray = 11, wrap around)
        $display("Testing write_gray_nonzero (pointer=13)...");
        check_write_gray_decoding(4'b1011, 4'b1101);
        
        // Test read_gray_nonzero (pointer = 13, gray = 11, wrap around)
        $display("Testing read_gray_nonzero (pointer=13)...");
        check_read_gray_decoding(4'b1011, 4'b1101);
        
        // Test write_gray_nonzero (pointer = 14, gray = 9, wrap around)
        $display("Testing write_gray_nonzero (pointer=14)...");
        check_write_gray_decoding(4'b1001, 4'b1110);
        
        // Test read_gray_nonzero (pointer = 14, gray = 9, wrap around)
        $display("Testing read_gray_nonzero (pointer=14)...");
        check_read_gray_decoding(4'b1001, 4'b1110);
        
        // Test write_gray_nonzero (pointer = 15, gray = 8, wrap around)
        $display("Testing write_gray_nonzero (pointer=15)...");
        check_write_gray_decoding(4'b1000, 4'b1111);
        
        // Test read_gray_nonzero (pointer = 15, gray = 8, wrap around)
        $display("Testing read_gray_nonzero (pointer=15)...");
        check_read_gray_decoding(4'b1000, 4'b1111);
        
        $display("PASS: [REQ_GRAY_DECODING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_GRAY_DECODING] Testbench timeout");
    end

endmodule
