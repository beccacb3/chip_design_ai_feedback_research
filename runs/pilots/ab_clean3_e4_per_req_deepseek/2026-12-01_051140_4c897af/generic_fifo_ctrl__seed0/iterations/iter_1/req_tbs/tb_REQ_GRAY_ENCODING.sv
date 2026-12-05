module tb_REQ_GRAY_ENCODING;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk, wrst_n, wen, rclk, rrst_n, ren;
    logic wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_waddr, mem_raddr;
    
    // Testbench signals
    logic [AWIDTH:0] wr_ptr, rd_ptr;
    logic [AWIDTH:0] wr_gray_expected, rd_gray_expected;
    
    // Clock generation
    initial begin
        wclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        rclk = 0;
        forever #7 rclk = ~rclk;
    end
    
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
    
    // Function to convert binary to Gray code
    function [AWIDTH:0] bin2gray;
        input [AWIDTH:0] bin;
        bin2gray = bin ^ (bin >> 1);
    endfunction
    
    // Task to check write pointer Gray encoding via internal signal
    task check_write_gray;
        input [AWIDTH:0] expected_wr_ptr;
        input string scenario;
        logic [AWIDTH:0] actual_gray;
        logic [AWIDTH:0] expected_gray;
        begin
            // Wait for write pointer to settle
            @(posedge wclk);
            #1;
            
            // Get actual Gray code from DUT internal signal
            actual_gray = dut.wr_gray;
            expected_gray = bin2gray(expected_wr_ptr);
            
            if (actual_gray !== expected_gray) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write pointer Gray encoding mismatch in %s scenario. Expected 0x%0h, got 0x%0h", 
                       scenario, expected_gray, actual_gray);
            end
        end
    endtask
    
    // Task to check read pointer Gray encoding via internal signal
    task check_read_gray;
        input [AWIDTH:0] expected_rd_ptr;
        input string scenario;
        logic [AWIDTH:0] actual_gray;
        logic [AWIDTH:0] expected_gray;
        begin
            // Wait for read pointer to settle
            @(posedge rclk);
            #1;
            
            // Get actual Gray code from DUT internal signal
            actual_gray = dut.rd_gray;
            expected_gray = bin2gray(expected_rd_ptr);
            
            if (actual_gray !== expected_gray) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read pointer Gray encoding mismatch in %s scenario. Expected 0x%0h, got 0x%0h", 
                       scenario, expected_gray, actual_gray);
            end
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            @(posedge wclk);
            @(posedge rclk);
            #1;
            wrst_n = 1;
            rrst_n = 1;
            #1;
        end
    endtask
    
    // Task to perform a write operation
    task do_write;
        begin
            @(posedge wclk);
            #1;
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
        end
    endtask
    
    // Task to perform a read operation
    task do_read;
        begin
            @(posedge rclk);
            #1;
            ren = 1;
            @(posedge rclk);
            #1;
            ren = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        wr_ptr = 0;
        rd_ptr = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Write pointer zero
        wr_ptr = 0;
        check_write_gray(wr_ptr, "write_pointer_zero");
        $display("INFO: [REQ_GRAY_ENCODING] Write pointer zero check passed");
        
        // Test 2: Read pointer zero
        rd_ptr = 0;
        check_read_gray(rd_ptr, "read_pointer_zero");
        $display("INFO: [REQ_GRAY_ENCODING] Read pointer zero check passed");
        
        // Test 3: Write pointer nonzero
        // Write data to advance write pointer
        wr_ptr = 0;
        for (int i = 0; i < 3; i++) begin
            do_write();
            wr_ptr = wr_ptr + 1;
            check_write_gray(wr_ptr, "write_pointer_nonzero");
        end
        $display("INFO: [REQ_GRAY_ENCODING] Write pointer nonzero check passed");
        
        // Test 4: Read pointer nonzero
        // Read data to advance read pointer
        rd_ptr = 0;
        for (int i = 0; i < 3; i++) begin
            do_read();
            rd_ptr = rd_ptr + 1;
            check_read_gray(rd_ptr, "read_pointer_nonzero");
        end
        $display("INFO: [REQ_GRAY_ENCODING] Read pointer nonzero check passed");
        
        // Test write pointer at maximum value
        wr_ptr = 0;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            do_write();
            wr_ptr = wr_ptr + 1;
        end
        check_write_gray(wr_ptr, "write_pointer_max");
        $display("INFO: [REQ_GRAY_ENCODING] Write pointer max check passed");
        
        // Test read pointer at maximum value
        rd_ptr = 0;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            do_read();
            rd_ptr = rd_ptr + 1;
        end
        check_read_gray(rd_ptr, "read_pointer_max");
        $display("INFO: [REQ_GRAY_ENCODING] Read pointer max check passed");
        
        // Test wrap-around behavior
        // Write pointer wraps to 0
        wr_ptr = 0;
        for (int i = 0; i < RAM_DEPTH + 1; i++) begin
            do_write();
            wr_ptr = wr_ptr + 1;
        end
        check_write_gray(wr_ptr, "write_pointer_wrap");
        $display("INFO: [REQ_GRAY_ENCODING] Write pointer wrap check passed");
        
        // Read pointer wraps to 0
        rd_ptr = 0;
        for (int i = 0; i < RAM_DEPTH + 1; i++) begin
            do_read();
            rd_ptr = rd_ptr + 1;
        end
        check_read_gray(rd_ptr, "read_pointer_wrap");
        $display("INFO: [REQ_GRAY_ENCODING] Read pointer wrap check passed");
        
        // Test specific Gray code values for write pointer
        // Reset write pointer first
        wrst_n = 0;
        @(posedge wclk);
        #1;
        wrst_n = 1;
        #1;
        wr_ptr = 0;
        
        // Test pointer value 1 (Gray: 1)
        do_write();
        wr_ptr = 1;
        check_write_gray(wr_ptr, "write_pointer_value_1");
        
        // Test pointer value 2 (Gray: 3)
        do_write();
        wr_ptr = 2;
        check_write_gray(wr_ptr, "write_pointer_value_2");
        
        // Test pointer value 3 (Gray: 2)
        do_write();
        wr_ptr = 3;
        check_write_gray(wr_ptr, "write_pointer_value_3");
        
        // Test pointer value 4 (Gray: 6)
        do_write();
        wr_ptr = 4;
        check_write_gray(wr_ptr, "write_pointer_value_4");
        
        // Test pointer value 5 (Gray: 7)
        do_write();
        wr_ptr = 5;
        check_write_gray(wr_ptr, "write_pointer_value_5");
        
        // Test pointer value 6 (Gray: 5)
        do_write();
        wr_ptr = 6;
        check_write_gray(wr_ptr, "write_pointer_value_6");
        
        // Test pointer value 7 (Gray: 4)
        do_write();
        wr_ptr = 7;
        check_write_gray(wr_ptr, "write_pointer_value_7");
        
        // Test pointer value 8 (Gray: 12)
        do_write();
        wr_ptr = 8;
        check_write_gray(wr_ptr, "write_pointer_value_8");
        
        // Test specific Gray code values for read pointer
        // Reset read pointer first
        rrst_n = 0;
        @(posedge rclk);
        #1;
        rrst_n = 1;
        #1;
        rd_ptr = 0;
        
        // Test pointer value 1 (Gray: 1)
        do_read();
        rd_ptr = 1;
        check_read_gray(rd_ptr, "read_pointer_value_1");
        
        // Test pointer value 2 (Gray: 3)
        do_read();
        rd_ptr = 2;
        check_read_gray(rd_ptr, "read_pointer_value_2");
        
        // Test pointer value 3 (Gray: 2)
        do_read();
        rd_ptr = 3;
        check_read_gray(rd_ptr, "read_pointer_value_3");
        
        // Test pointer value 4 (Gray: 6)
        do_read();
        rd_ptr = 4;
        check_read_gray(rd_ptr, "read_pointer_value_4");
        
        // Test pointer value 5 (Gray: 7)
        do_read();
        rd_ptr = 5;
        check_read_gray(rd_ptr, "read_pointer_value_5");
        
        // Test pointer value 6 (Gray: 5)
        do_read();
        rd_ptr = 6;
        check_read_gray(rd_ptr, "read_pointer_value_6");
        
        // Test pointer value 7 (Gray: 4)
        do_read();
        rd_ptr = 7;
        check_read_gray(rd_ptr, "read_pointer_value_7");
        
        // Test pointer value 8 (Gray: 12)
        do_read();
        rd_ptr = 8;
        check_read_gray(rd_ptr, "read_pointer_value_8");
        
        $display("PASS: [REQ_GRAY_ENCODING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Testbench timeout");
    end
    
endmodule
