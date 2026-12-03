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
    
    // Task to check gray decoding in write domain
    task check_write_gray_decoding;
        input [AWIDTH:0] test_gray;
        input [AWIDTH:0] expected_binary;
        logic [AWIDTH:0] actual_binary;
        integer i;
        begin
            // Wait for synchronization to settle
            repeat (4) @(posedge wclk);
            
            // The synchronized gray code should be converted back to binary
            // We can verify this by checking the write pointer behavior
            // Since we can't directly access internal signals, we verify through
            // the observable behavior of the FIFO
            
            // For write_gray_zero: when write pointer is 0, gray is 0
            // For write_gray_nonzero: when write pointer is non-zero, gray is non-zero
            
            // Verify through FIFO operations
            if (test_gray == 0) begin
                // Check that FIFO is empty initially (write pointer = 0)
                if (rempty !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero - FIFO should be empty when write pointer is 0");
                end
            end else begin
                // For non-zero gray code, verify the conversion by writing data
                // and checking the write address
                if (test_gray != 0) begin
                    // Write one item and check the address
                    @(negedge wclk);
                    wen = 1;
                    @(posedge wclk);
                    #1;
                    wen = 0;
                    
                    // The write address should be the binary equivalent of the gray code
                    if (mem_waddr !== expected_binary) begin
                        $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero - Expected write address %0d, got %0d", 
                               expected_binary, mem_waddr);
                    end
                end
            end
            test_count++;
        end
    endtask
    
    // Task to check read gray decoding
    task check_read_gray_decoding;
        input [AWIDTH:0] test_gray;
        input [AWIDTH:0] expected_binary;
        begin
            // Wait for synchronization to settle
            repeat (4) @(posedge rclk);
            
            // For read_gray_zero: when read pointer is 0, gray is 0
            // For read_gray_nonzero: when read pointer is non-zero, gray is non-zero
            
            if (test_gray == 0) begin
                // Check that FIFO is empty initially (read pointer = 0)
                if (rempty !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_zero - FIFO should be empty when read pointer is 0");
                end
            end else begin
                // For non-zero gray code, verify the conversion by reading data
                // First write some data to the FIFO
                @(negedge wclk);
                wen = 1;
                @(posedge wclk);
                #1;
                wen = 0;
                
                // Now read and check the read address
                @(negedge rclk);
                ren = 1;
                @(posedge rclk);
                #1;
                ren = 0;
                
                // The read address should be the binary equivalent of the gray code
                if (mem_raddr !== expected_binary) begin
                    $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero - Expected read address %0d, got %0d",
                           expected_binary, mem_raddr);
                end
            end
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Reset sequence
        wrst_n = 0;
        rrst_n = 0;
        repeat (5) @(posedge wclk);
        repeat (5) @(posedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        repeat (5) @(posedge wclk);
        repeat (5) @(posedge rclk);
        
        // Test write_gray_zero
        // Write pointer = 0, gray = 0
        $display("Testing write_gray_zero...");
        check_write_gray_decoding(4'b0000, 4'b0000);
        
        // Test write_gray_nonzero
        // Write pointer = 1, gray = 1
        $display("Testing write_gray_nonzero...");
        check_write_gray_decoding(4'b0001, 4'b0001);
        
        // Test read_gray_zero
        // Read pointer = 0, gray = 0
        $display("Testing read_gray_zero...");
        check_read_gray_decoding(4'b0000, 4'b0000);
        
        // Test read_gray_nonzero
        // Read pointer = 1, gray = 1
        $display("Testing read_gray_nonzero...");
        check_read_gray_decoding(4'b0001, 4'b0001);
        
        // Additional test: verify gray decoding with more complex values
        // Write pointer = 2, gray = 3
        $display("Testing write_gray_nonzero (pointer=2)...");
        check_write_gray_decoding(4'b0011, 4'b0010);
        
        // Read pointer = 2, gray = 3
        $display("Testing read_gray_nonzero (pointer=2)...");
        check_read_gray_decoding(4'b0011, 4'b0010);
        
        // Write pointer = 3, gray = 2
        $display("Testing write_gray_nonzero (pointer=3)...");
        check_write_gray_decoding(4'b0010, 4'b0011);
        
        // Read pointer = 3, gray = 2
        $display("Testing read_gray_nonzero (pointer=3)...");
        check_read_gray_decoding(4'b0010, 4'b0011);
        
        // Write pointer = 4, gray = 6
        $display("Testing write_gray_nonzero (pointer=4)...");
        check_write_gray_decoding(4'b0110, 4'b0100);
        
        // Read pointer = 4, gray = 6
        $display("Testing read_gray_nonzero (pointer=4)...");
        check_read_gray_decoding(4'b0110, 4'b0100);
        
        // Write pointer = 5, gray = 7
        $display("Testing write_gray_nonzero (pointer=5)...");
        check_write_gray_decoding(4'b0111, 4'b0101);
        
        // Read pointer = 5, gray = 7
        $display("Testing read_gray_nonzero (pointer=5)...");
        check_read_gray_decoding(4'b0111, 4'b0101);
        
        // Write pointer = 6, gray = 5
        $display("Testing write_gray_nonzero (pointer=6)...");
        check_write_gray_decoding(4'b0101, 4'b0110);
        
        // Read pointer = 6, gray = 5
        $display("Testing read_gray_nonzero (pointer=6)...");
        check_read_gray_decoding(4'b0101, 4'b0110);
        
        // Write pointer = 7, gray = 4
        $display("Testing write_gray_nonzero (pointer=7)...");
        check_write_gray_decoding(4'b0100, 4'b0111);
        
        // Read pointer = 7, gray = 4
        $display("Testing read_gray_nonzero (pointer=7)...");
        check_read_gray_decoding(4'b0100, 4'b0111);
        
        // Write pointer = 8, gray = 12 (wrap around)
        $display("Testing write_gray_nonzero (pointer=8)...");
        check_write_gray_decoding(4'b1100, 4'b1000);
        
        // Read pointer = 8, gray = 12 (wrap around)
        $display("Testing read_gray_nonzero (pointer=8)...");
        check_read_gray_decoding(4'b1100, 4'b1000);
        
        // Write pointer = 9, gray = 13 (wrap around)
        $display("Testing write_gray_nonzero (pointer=9)...");
        check_write_gray_decoding(4'b1101, 4'b1001);
        
        // Read pointer = 9, gray = 13 (wrap around)
        $display("Testing read_gray_nonzero (pointer=9)...");
        check_read_gray_decoding(4'b1101, 4'b1001);
        
        // Write pointer = 10, gray = 15 (wrap around)
        $display("Testing write_gray_nonzero (pointer=10)...");
        check_write_gray_decoding(4'b1111, 4'b1010);
        
        // Read pointer = 10, gray = 15 (wrap around)
        $display("Testing read_gray_nonzero (pointer=10)...");
        check_read_gray_decoding(4'b1111, 4'b1010);
        
        // Write pointer = 11, gray = 14 (wrap around)
        $display("Testing write_gray_nonzero (pointer=11)...");
        check_write_gray_decoding(4'b1110, 4'b1011);
        
        // Read pointer = 11, gray = 14 (wrap around)
        $display("Testing read_gray_nonzero (pointer=11)...");
        check_read_gray_decoding(4'b1110, 4'b1011);
        
        // Write pointer = 12, gray = 10 (wrap around)
        $display("Testing write_gray_nonzero (pointer=12)...");
        check_write_gray_decoding(4'b1010, 4'b1100);
        
        // Read pointer = 12, gray = 10 (wrap around)
        $display("Testing read_gray_nonzero (pointer=12)...");
        check_read_gray_decoding(4'b1010, 4'b1100);
        
        // Write pointer = 13, gray = 11 (wrap around)
        $display("Testing write_gray_nonzero (pointer=13)...");
        check_write_gray_decoding(4'b1011, 4'b1101);
        
        // Read pointer = 13, gray = 11 (wrap around)
        $display("Testing read_gray_nonzero (pointer=13)...");
        check_read_gray_decoding(4'b1011, 4'b1101);
        
        // Write pointer = 14, gray = 9 (wrap around)
        $display("Testing write_gray_nonzero (pointer=14)...");
        check_write_gray_decoding(4'b1001, 4'b1110);
        
        // Read pointer = 14, gray = 9 (wrap around)
        $display("Testing read_gray_nonzero (pointer=14)...");
        check_read_gray_decoding(4'b1001, 4'b1110);
        
        // Write pointer = 15, gray = 8 (wrap around)
        $display("Testing write_gray_nonzero (pointer=15)...");
        check_write_gray_decoding(4'b1000, 4'b1111);
        
        // Read pointer = 15, gray = 8 (wrap around)
        $display("Testing read_gray_nonzero (pointer=15)...");
        check_read_gray_decoding(4'b1000, 4'b1111);
        
        $display("PASS: [REQ_GRAY_DECODING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_GRAY_DECODING] Testbench timeout");
    end

endmodule
