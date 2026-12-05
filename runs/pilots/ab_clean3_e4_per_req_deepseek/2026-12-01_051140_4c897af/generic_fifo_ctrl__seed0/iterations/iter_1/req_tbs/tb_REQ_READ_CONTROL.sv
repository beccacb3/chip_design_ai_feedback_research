module tb_REQ_READ_CONTROL;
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
    
    // Testbench variables
    logic [AWIDTH:0] expected_rd_ptr = 0;
    logic expected_mem_ren;
    logic expected_rempty;
    int fill_level = 0;
    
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
    
    // Task to fill FIFO to a specific level
    task automatic fill_fifo(input int level);
        begin
            wen = 1;
            repeat (level) begin
                @(posedge wclk);
                #1;
            end
            wen = 0;
            fill_level = level;
        end
    endtask
    
    // Task to check read pointer and related signals
    task automatic check_read_state(input string scenario);
        begin
            #1;
            if (mem_raddr !== expected_rd_ptr) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_raddr mismatch. Expected %0d, got %0d", 
                       scenario, expected_rd_ptr, mem_raddr);
            end
            if (mem_ren !== expected_mem_ren) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_ren mismatch. Expected %0b, got %0b", 
                       scenario, expected_mem_ren, mem_ren);
            end
            if (rempty !== expected_rempty) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: rempty mismatch. Expected %0b, got %0b", 
                       scenario, expected_rempty, rempty);
            end
        end
    endtask
    
    // Task to perform one read operation
    task automatic do_read(input logic read_enable, input string scenario);
        begin
            // Set expected values before clock edge
            expected_mem_ren = read_enable && !rempty;
            if (read_enable && !rempty) begin
                expected_rd_ptr = expected_rd_ptr + 1;
                if (expected_rd_ptr == RAM_DEPTH) expected_rd_ptr = 0;
                fill_level = fill_level - 1;
            end
            
            // Apply stimulus
            ren = read_enable;
            @(posedge rclk);
            #1;
            
            // Check after clock edge
            check_read_state(scenario);
            
            // Update expected empty status
            expected_rempty = (fill_level == 0);
        end
    endtask
    
    // Initial test sequence
    initial begin
        // Initialize
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        expected_rd_ptr = 0;
        fill_level = 0;
        
        // Release resets
        @(posedge wclk);
        #1;
        wrst_n = 1;
        @(posedge rclk);
        #1;
        rrst_n = 1;
        #1;
        
        // Scenario: read_reset - Check read pointer is cleared after reset
        expected_rd_ptr = 0;
        expected_mem_ren = 0;
        expected_rempty = 1;
        check_read_state("read_reset");
        
        // Fill FIFO with some data
        fill_fifo(4);
        #1;
        
        // Scenario: accepted_read - Read when FIFO has data
        expected_rempty = 0;
        do_read(1, "accepted_read");
        
        // Scenario: read_disabled - Read enable not asserted
        expected_rempty = 0;
        do_read(0, "read_disabled");
        
        // Scenario: empty_read_request - Read when FIFO is empty
        // First empty the FIFO (3 entries remain after accepted_read)
        expected_rempty = 0;
        do_read(1, "empty_read_request_prep1");
        do_read(1, "empty_read_request_prep2");
        do_read(1, "empty_read_request_prep3");
        
        // Now FIFO should be empty, pointer should be at 4
        expected_rempty = 1;
        expected_rd_ptr = 4; // Correct pointer after 4 reads
        do_read(1, "empty_read_request");
        
        // Scenario: read_pointer_wrap - Fill and read to test wrap
        fill_fifo(8); // Fill to full
        #1;
        
        // Read all 8 entries to wrap around
        expected_rempty = 0;
        for (int i = 0; i < 8; i++) begin
            do_read(1, "read_pointer_wrap");
        end
        
        // Check that pointer wrapped correctly
        expected_rempty = 1;
        expected_rd_ptr = 0;
        check_read_state("read_pointer_wrap_final");
        
        // All tests passed
        $display("PASS: [REQ_READ_CONTROL]");
        $finish;
    end
    
    // Watchdog timeout
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_READ_CONTROL] Testbench timeout");
    end
    
endmodule
