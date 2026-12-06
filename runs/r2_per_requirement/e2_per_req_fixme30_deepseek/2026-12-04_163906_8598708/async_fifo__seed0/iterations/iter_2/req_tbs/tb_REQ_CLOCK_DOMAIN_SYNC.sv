module tb_REQ_CLOCK_DOMAIN_SYNC;
    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam AW = 2;
    
    // DUT signals
    logic wr_clk = 0;
    logic wr_reset_n = 0;
    logic wr_en = 0;
    logic [W-1:0] wr_data = 0;
    logic full, afull;
    logic rd_clk = 0;
    logic rd_reset_n = 0;
    logic rd_en = 0;
    logic empty, aempty;
    logic [W-1:0] rd_data;
    
    // Clock generation
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;
    
    // DUT instantiation
    async_fifo #(.W(W), .DP(DP)) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );
    
    // Task: Wait for clock edge with settling delay
    task wait_wr_clk;
        @(posedge wr_clk);
        #1;
    endtask
    
    task wait_rd_clk;
        @(posedge rd_clk);
        #1;
    endtask
    
    // Task: Reset both domains
    task reset_dut;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        repeat (4) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (4) begin
            wait_wr_clk();
            wait_rd_clk();
        end
    endtask
    
    // Task: Write data to FIFO
    task write_data(input [W-1:0] data);
        // Wait for write clock edge, then assert write enable
        wait_wr_clk();
        wr_en = 1;
        wr_data = data;
        // Wait for data to be sampled
        wait_wr_clk();
        wr_en = 0;
        wr_data = 0;
    endtask
    
    // Task: Read data from FIFO and return the data
    task automatic read_data(output [W-1:0] data);
        // Assert read enable
        wait_rd_clk();
        rd_en = 1;
        // Wait for the read to be sampled
        wait_rd_clk();
        rd_en = 0;
        // Wait for registered output (RD_FAST=1) to update
        // Need two additional clock edges: one for the read to complete
        // and one for the registered output to update
        wait_rd_clk();
        wait_rd_clk();
        data = rd_data;
    endtask
    
    // Task: Check read pointer synchronization (pending state)
    task check_read_pointer_pending;
        logic [W-1:0] read_val;
        
        // Write 2 entries, then read 1 to create pending read pointer
        write_data(8'h11);
        write_data(8'h22);
        read_data(read_val);
        if (read_val !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending first read mismatch");
        end
        
        // Wait for synchronization to settle
        repeat (10) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        
        // Verify FIFO still functions correctly after sync
        write_data(8'h33);
        read_data(read_val);
        if (read_val !== 8'h22) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending data mismatch after sync");
        end
        
        // Verify FIFO can continue operations
        read_data(read_val);
        if (read_val !== 8'h33) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending subsequent read mismatch");
        end
    endtask
    
    // Task: Check read pointer synchronization (aligned state)
    task check_read_pointer_aligned;
        logic [W-1:0] read_val;
        
        // Write and read same number of entries to align pointers
        write_data(8'hAA);
        write_data(8'hBB);
        read_data(read_val);
        if (read_val !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned first read mismatch");
        end
        read_data(read_val);
        if (read_val !== 8'hBB) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned second read mismatch");
        end
        
        // Wait for synchronization
        repeat (10) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        
        // Verify FIFO is empty
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned FIFO not empty after alignment");
        end
        
        // Write and read to verify operation
        write_data(8'hCC);
        read_data(read_val);
        if (read_val !== 8'hCC) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned data mismatch");
        end
    endtask
    
    // Task: Check write pointer synchronization (pending state)
    task check_write_pointer_pending;
        logic [W-1:0] read_val;
        
        // Write 3 entries, read 1 to create pending write pointer
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        read_data(read_val);
        if (read_val !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending first read mismatch");
        end
        
        // Wait for synchronization
        repeat (10) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        
        // Verify FIFO can still write
        write_data(8'h44);
        
        // Read all entries and verify
        read_data(read_val);
        if (read_val !== 8'h22) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending first read mismatch");
        end
        read_data(read_val);
        if (read_val !== 8'h33) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending second read mismatch");
        end
        read_data(read_val);
        if (read_val !== 8'h44) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending third read mismatch");
        end
    endtask
    
    // Task: Check write pointer synchronization (aligned state)
    task check_write_pointer_aligned;
        logic [W-1:0] read_val;
        
        // Write and read same number to align
        write_data(8'h55);
        write_data(8'h66);
        read_data(read_val);
        if (read_val !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned first read mismatch");
        end
        read_data(read_val);
        if (read_val !== 8'h66) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned second read mismatch");
        end
        
        // Wait for synchronization
        repeat (10) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        
        // Verify FIFO is empty
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned FIFO not empty");
        end
        
        // Write and verify
        write_data(8'h77);
        read_data(read_val);
        if (read_val !== 8'h77) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned data mismatch");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Reset DUT
        reset_dut();
        
        // Run all synchronization checks
        check_read_pointer_pending();
        reset_dut();
        
        check_read_pointer_aligned();
        reset_dut();
        
        check_write_pointer_pending();
        reset_dut();
        
        check_write_pointer_aligned();
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Test timeout");
    end
    
endmodule
