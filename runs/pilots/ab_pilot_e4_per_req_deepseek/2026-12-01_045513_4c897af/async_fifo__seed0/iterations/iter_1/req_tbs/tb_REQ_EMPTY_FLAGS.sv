module tb_REQ_EMPTY_FLAGS;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    
    // DUT signals
    logic wr_clk, wr_reset_n, wr_en;
    logic [W-1:0] wr_data;
    logic full, afull;
    logic rd_clk, rd_reset_n, rd_en;
    logic empty, aempty;
    logic [W-1:0] rd_data;
    
    // Clock generation
    logic wr_clk_en = 1;
    logic rd_clk_en = 1;
    
    initial begin
        wr_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end
    
    initial begin
        rd_clk = 0;
        forever #7 rd_clk = ~rd_clk;
    end
    
    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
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
    
    // Testbench control
    int error_count = 0;
    int write_count = 0;
    int read_count = 0;
    
    // Task to reset both domains
    task reset_dut;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
    endtask
    
    // Task to write data
    task write_data;
        input [W-1:0] data;
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        write_count++;
    endtask
    
    // Task to read data
    task read_data;
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        read_count++;
    endtask
    
    // Task to check empty flag
    task check_empty;
        input logic expected;
        input string context;
        @(posedge rd_clk);
        #1;
        if (empty !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s: empty = %b, expected %b", context, empty, expected);
        end
    endtask
    
    // Task to check aempty flag
    task check_aempty;
        input logic expected;
        input string context;
        @(posedge rd_clk);
        #1;
        if (aempty !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s: aempty = %b, expected %b", context, aempty, expected);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Reset DUT
        reset_dut;
        
        // Test 1: empty_asserted - After reset, FIFO should be empty
        check_empty(1, "After reset");
        check_aempty(1, "After reset");
        
        // Test 2: Write one entry, check empty deasserted
        write_data(8'hA5);
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After one write");
        check_aempty(1, "After one write (almost empty)");
        
        // Test 3: Write more entries to fill FIFO
        write_data(8'h5A);
        write_data(8'hFF);
        write_data(8'h00);
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After four writes");
        check_aempty(0, "After four writes (not almost empty)");
        
        // Test 4: Read all entries, check empty reasserted
        read_data;
        read_data;
        read_data;
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(1, "After reading all entries");
        check_aempty(1, "After reading all entries");
        
        // Test 5: Write and read simultaneously to test empty deassertion
        write_data(8'h11);
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After write with simultaneous read");
        check_aempty(1, "After write with simultaneous read");
        
        // Test 6: Read the remaining entry
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(1, "After reading last entry");
        check_aempty(1, "After reading last entry");
        
        // Test 7: Write two entries, check not almost empty
        write_data(8'h22);
        write_data(8'h33);
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After two writes");
        check_aempty(0, "After two writes (not almost empty)");
        
        // Test 8: Read one entry, check almost empty
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After one read from two entries");
        check_aempty(1, "After one read from two entries (almost empty)");
        
        // Test 9: Read last entry, check empty
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(1, "After reading last entry again");
        check_aempty(1, "After reading last entry again");
        
        // Test 10: Write one entry, read it, check empty
        write_data(8'h44);
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(1, "After write and read same entry");
        check_aempty(1, "After write and read same entry");
        
        // Test 11: Write multiple entries, read one, check not empty
        write_data(8'h55);
        write_data(8'h66);
        write_data(8'h77);
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After multiple writes and one read");
        check_aempty(0, "After multiple writes and one read");
        
        // Test 12: Read all remaining entries
        read_data;
        read_data;
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(1, "After reading all remaining entries");
        check_aempty(1, "After reading all remaining entries");
        
        // Test 13: Write one entry, check empty deasserted after sync
        write_data(8'h88);
        // Wait for synchronization
        repeat (10) @(posedge rd_clk);
        check_empty(0, "After final write");
        check_aempty(1, "After final write");
        
        // Clean up
        read_data;
        repeat (10) @(posedge rd_clk);
        
        $display("PASS: [REQ_EMPTY_FLAGS]");
        $finish;
    end
    
endmodule
