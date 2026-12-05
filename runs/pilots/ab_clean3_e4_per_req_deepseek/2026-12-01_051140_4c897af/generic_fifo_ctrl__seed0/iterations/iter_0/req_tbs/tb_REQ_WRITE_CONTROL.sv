module tb_REQ_WRITE_CONTROL;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    reg wclk, wrst_n, wen, rclk, rrst_n, ren;
    wire wfull, walmost_full, mem_wen;
    wire [AWIDTH:0] mem_waddr;
    wire rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_raddr;
    
    // Testbench control
    integer errors = 0;
    reg [AWIDTH:0] expected_waddr;
    reg expected_wen;
    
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
    initial begin
        wclk = 0;
        rclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        forever #5 rclk = ~rclk;
    end
    
    // Task to check write pointer and mem_wen
    task check_write_state;
        input [AWIDTH:0] expected_addr;
        input expected_mem_wen;
        input string check_name;
        begin
            @(negedge wclk);
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr = %0d, expected %0d", 
                       check_name, mem_waddr, expected_addr);
            end
            if (mem_wen !== expected_mem_wen) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_wen = %0b, expected %0b", 
                       check_name, mem_wen, expected_mem_wen);
            end
        end
    endtask
    
    // Task to perform write operation
    task do_write;
        input reg write_enable;
        begin
            wen = write_enable;
            @(posedge wclk);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wrst_n = 0;
        wen = 0;
        rrst_n = 0;
        ren = 0;
        expected_waddr = 0;
        expected_wen = 0;
        
        // Reset sequence
        @(negedge wclk);
        wrst_n = 1;
        rrst_n = 1;
        @(negedge wclk);
        
        // Test 1: write_reset - Check write pointer cleared to zero
        // First, write some data to advance pointer
        expected_waddr = 0;
        do_write(1); // Write at address 0
        expected_waddr = 1;
        check_write_state(expected_waddr, 1, "After first write");
        
        // Now assert reset
        @(negedge wclk);
        wrst_n = 0;
        @(negedge wclk);
        @(negedge wclk);
        
        // Check pointer cleared to zero
        check_write_state(0, 0, "write_reset");
        
        // Release reset
        @(negedge wclk);
        wrst_n = 1;
        @(negedge wclk);
        
        // Test 2: accepted_write - Write when not full
        expected_waddr = 0;
        do_write(1);
        expected_waddr = 1;
        check_write_state(expected_waddr, 1, "accepted_write");
        
        // Test 3: write_disabled - Write enable deasserted
        do_write(0);
        check_write_state(expected_waddr, 0, "write_disabled");
        
        // Test 4: blocked_full_write - Write when FIFO is full
        // Fill the FIFO completely
        // We need to write RAM_DEPTH times to fill it
        // But we also need to read to allow writes (since full is based on pointer comparison)
        // For simplicity, we'll fill until wfull is asserted
        // Note: With CLOCK_CROSSING=1, full detection uses synchronized pointers
        // We'll write until wfull is asserted
        expected_waddr = 1; // Already at 1 from previous write
        while (!wfull) begin
            do_write(1);
            if (!wfull) begin
                expected_waddr = (expected_waddr + 1) % RAM_DEPTH;
            end
            check_write_state(expected_waddr, 1, "filling_fifo");
        end
        
        // Now try to write when full
        do_write(1);
        // Write should be blocked - mem_wen should be 0
        check_write_state(expected_waddr, 0, "blocked_full_write");
        
        // Test 5: write_pointer_wrap - Write pointer wraps around
        // Reset the FIFO first
        @(negedge wclk);
        wrst_n = 0;
        @(negedge wclk);
        @(negedge wclk);
        wrst_n = 1;
        @(negedge wclk);
        
        // Write to fill and wrap around
        expected_waddr = 0;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            do_write(1);
            expected_waddr = (i + 1) % RAM_DEPTH;
            check_write_state(expected_waddr, 1, $sformatf("write_pointer_wrap_%0d", i));
        end
        
        // Verify wrap occurred (pointer should be back to 0)
        if (expected_waddr !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_pointer_wrap: Expected wrap to 0, got %0d", expected_waddr);
        end
        
        // Additional check: mem_waddr matches expected after wrap
        check_write_state(0, 1, "write_pointer_wrap_final");
        
        // All tests passed
        $display("PASS: [REQ_WRITE_CONTROL]");
        $finish;
    end
    
endmodule
