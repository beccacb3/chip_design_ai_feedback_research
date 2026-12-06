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
    logic [AWIDTH:0] expected_rd_ptr;
    logic [AWIDTH:0] expected_mem_raddr;
    logic expected_mem_ren;
    logic expected_rempty;
    integer write_count = 0;
    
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
    
    // Task to check read pointer and related signals
    task check_read_state(input string scenario);
        begin
            if (mem_raddr !== expected_mem_raddr) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_raddr mismatch. Expected %0d, got %0d", 
                       scenario, expected_mem_raddr, mem_raddr);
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
    
    // Task to apply read clock edge
    task apply_read_clk_edge();
        begin
            @(posedge rclk);
            #1; // Small delay to avoid race conditions
        end
    endtask
    
    // Task to apply write clock edge
    task apply_write_clk_edge();
        begin
            @(posedge wclk);
            #1; // Small delay to avoid race conditions
        end
    endtask
    
    // Task to reset both domains
    task reset_both_domains();
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            apply_write_clk_edge();
            apply_read_clk_edge();
            #1;
            wrst_n = 1;
            rrst_n = 1;
            apply_write_clk_edge();
            apply_read_clk_edge();
            #1;
        end
    endtask
    
    // Task to write a single item to FIFO
    task write_item();
        begin
            // Wait for not full
            while (wfull) begin
                apply_write_clk_edge();
            end
            // Assert write enable
            wen = 1;
            apply_write_clk_edge();
            wen = 0;
            write_count = write_count + 1;
            #1;
        end
    endtask
    
    // Task to fill FIFO with specified number of items
    task fill_fifo(input integer num_items);
        integer i;
        begin
            for (i = 0; i < num_items; i++) begin
                write_item();
            end
        end
    endtask
    
    // Task to reset read side only
    task reset_read_side();
        begin
            rrst_n = 0;
            apply_read_clk_edge();
            rrst_n = 1;
            apply_read_clk_edge();
            #1;
        end
    endtask
    
    // Test scenario: read_reset
    task test_read_reset();
        begin
            $display("Testing read_reset scenario...");
            
            // Reset both domains
            reset_both_domains();
            
            // Fill FIFO with 4 items
            fill_fifo(4);
            
            // Assert read reset
            rrst_n = 0;
            expected_rd_ptr = 0;
            expected_mem_raddr = 0;
            expected_mem_ren = 0;
            expected_rempty = 1;
            
            // Apply read clock edge
            apply_read_clk_edge();
            
            // Check reset state
            check_read_state("read_reset");
            
            // Deassert reset
            rrst_n = 1;
            apply_read_clk_edge();
            
            // Verify still in reset state
            check_read_state("read_reset_deassert");
        end
    endtask
    
    // Test scenario: accepted_read
    task test_accepted_read();
        integer i;
        begin
            $display("Testing accepted_read scenario...");
            
            // Reset both domains
            reset_both_domains();
            
            // Fill FIFO with 4 items
            fill_fifo(4);
            
            // Reset read side
            reset_read_side();
            
            // Perform reads
            for (i = 0; i < 4; i++) begin
                expected_rd_ptr = i;
                expected_mem_raddr = i;
                expected_mem_ren = 1;
                expected_rempty = 0;
                
                // Assert read enable
                ren = 1;
                apply_read_clk_edge();
                
                // Check state
                check_read_state($sformatf("accepted_read_%0d", i));
                
                // Deassert read enable
                ren = 0;
                apply_read_clk_edge();
            end
            
            // Check final state - mem_raddr reflects current read pointer (3), not next (4)
            expected_rd_ptr = 4;
            expected_mem_raddr = 3;  // Last valid read address
            expected_mem_ren = 0;
            expected_rempty = 1;
            check_read_state("accepted_read_final");
        end
    endtask
    
    // Test scenario: empty_read_request
    task test_empty_read_request();
        begin
            $display("Testing empty_read_request scenario...");
            
            // Reset both domains
            reset_both_domains();
            
            // Ensure FIFO is empty
            apply_read_clk_edge();
            
            // Try to read from empty FIFO
            expected_rd_ptr = 0;
            expected_mem_raddr = 0;
            expected_mem_ren = 0;
            expected_rempty = 1;
            
            ren = 1;
            apply_read_clk_edge();
            
            // Check that pointer didn't advance
            check_read_state("empty_read_request");
            
            ren = 0;
            apply_read_clk_edge();
        end
    endtask
    
    // Test scenario: read_disabled
    task test_read_disabled();
        begin
            $display("Testing read_disabled scenario...");
            
            // Reset both domains
            reset_both_domains();
            
            // Fill FIFO with 2 items
            fill_fifo(2);
            
            // Reset read side
            reset_read_side();
            
            // Read one item
            ren = 1;
            apply_read_clk_edge();
            ren = 0;
            
            // Check state after read
            expected_rd_ptr = 1;
            expected_mem_raddr = 1;
            expected_mem_ren = 0;
            expected_rempty = 0;
            check_read_state("read_disabled_after_read");
            
            // Disable read and check pointer doesn't change
            apply_read_clk_edge();
            check_read_state("read_disabled_no_change");
            
            // Apply multiple clock edges with read disabled
            apply_read_clk_edge();
            apply_read_clk_edge();
            check_read_state("read_disabled_multiple_edges");
        end
    endtask
    
    // Test scenario: read_pointer_wrap
    task test_read_pointer_wrap();
        integer i;
        begin
            $display("Testing read_pointer_wrap scenario...");
            
            // Reset both domains
            reset_both_domains();
            
            // Fill FIFO with RAM_DEPTH items
            fill_fifo(RAM_DEPTH);
            
            // Reset read side
            reset_read_side();
            
            // Read all items to wrap pointer
            for (i = 0; i < RAM_DEPTH; i++) begin
                expected_rd_ptr = i;
                expected_mem_raddr = i;
                expected_mem_ren = 1;
                expected_rempty = 0;
                
                ren = 1;
                apply_read_clk_edge();
                check_read_state($sformatf("read_pointer_wrap_%0d", i));
                ren = 0;
                apply_read_clk_edge();
            end
            
            // Check wrap condition - mem_raddr reflects last valid read address
            expected_rd_ptr = RAM_DEPTH;
            expected_mem_raddr = RAM_DEPTH - 1;  // Last valid read address
            expected_mem_ren = 0;
            expected_rempty = 1;
            check_read_state("read_pointer_wrap_final");
            
            // Verify wrap by reading again after filling
            fill_fifo(1);
            
            // Reset read side
            reset_read_side();
            
            // Read the item
            expected_rd_ptr = 0;
            expected_mem_raddr = 0;
            expected_mem_ren = 1;
            expected_rempty = 0;
            
            ren = 1;
            apply_read_clk_edge();
            check_read_state("read_pointer_wrap_after_fill");
            ren = 0;
        end
    endtask
    
    // Main test flow
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        wrst_n = 0;
        rrst_n = 0;
        
        // Wait for initial reset
        repeat (2) begin
            apply_write_clk_edge();
            apply_read_clk_edge();
        end
        #1;
        
        // Run all test scenarios
        test_read_reset();
        test_accepted_read();
        test_empty_read_request();
        test_read_disabled();
        test_read_pointer_wrap();
        
        // All tests passed
        $display("PASS: [REQ_READ_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_READ_CONTROL] Testbench timeout");
    end
    
endmodule
