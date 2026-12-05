module tb_REQ_POINTER_WRAPAROUND;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam AW = 2;
    
    // Signals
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
    
    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(1),
        .RD_FAST(1),
        .FULL_DP(DP),
        .EMPTY_DP(0)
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
    
    // Clock generation
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;
    
    // Task: Reset both domains
    task reset_dut();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
    endtask
    
    // Task: Write data - drive at negedge, sample at posedge
    task write_data(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        @(negedge wr_clk);
        wr_en = 0;
        #1; // Small delay to ensure deassertion settles
    endtask
    
    // Task: Read data - sample after output settles
    task read_data(output [W-1:0] data);
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        @(negedge rd_clk);
        rd_en = 0;
        #1; // Wait for registered output to settle
        data = rd_data;
    endtask
    
    // Task: Check full/empty status with synchronization delay
    task check_status(input logic exp_full, input logic exp_empty);
        // Wait for write domain status to settle
        repeat (2) @(negedge wr_clk);
        #1;
        if (full !== exp_full) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full status mismatch: expected %0d, got %0d", exp_full, full);
        end
        // Wait for read domain status to settle
        repeat (2) @(negedge rd_clk);
        #1;
        if (empty !== exp_empty) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty status mismatch: expected %0d, got %0d", exp_empty, empty);
        end
    endtask
    
    // Test: write_count_normal
    task test_write_count_normal();
        logic [W-1:0] data;
        $display("Testing write_count_normal...");
        reset_dut();
        
        // Write 2 entries (less than depth)
        for (int i = 0; i < 2; i++) begin
            write_data(i);
        end
        
        // Check not full, not empty
        check_status(0, 0);
        
        // Read back and verify
        for (int i = 0; i < 2; i++) begin
            read_data(data);
            if (data !== i) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch in write_count_normal: expected %0d, got %0d", i, data);
            end
        end
        
        // Should be empty now
        check_status(0, 1);
    endtask
    
    // Test: write_count_wrapped
    task test_write_count_wrapped();
        logic [W-1:0] data;
        $display("Testing write_count_wrapped...");
        reset_dut();
        
        // Fill FIFO completely (DP entries)
        for (int i = 0; i < DP; i++) begin
            write_data(i);
        end
        
        // Check full
        check_status(1, 0);
        
        // Read all entries
        for (int i = 0; i < DP; i++) begin
            read_data(data);
            if (data !== i) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch in write_count_wrapped: expected %0d, got %0d", i, data);
            end
        end
        
        // Should be empty
        check_status(0, 1);
        
        // Write again to test wraparound
        for (int i = 0; i < DP; i++) begin
            write_data(i + 10);
        end
        
        // Read and verify wrapped data
        for (int i = 0; i < DP; i++) begin
            read_data(data);
            if (data !== (i + 10)) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Wrapped data mismatch: expected %0d, got %0d", i+10, data);
            end
        end
        
        check_status(0, 1);
    endtask
    
    // Test: read_count_normal
    task test_read_count_normal();
        logic [W-1:0] data;
        $display("Testing read_count_normal...");
        reset_dut();
        
        // Write 3 entries
        for (int i = 0; i < 3; i++) begin
            write_data(i * 2);
        end
        
        // Read 2 entries (not all)
        for (int i = 0; i < 2; i++) begin
            read_data(data);
            if (data !== (i * 2)) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch in read_count_normal: expected %0d, got %0d", i*2, data);
            end
        end
        
        // Should not be empty
        check_status(0, 0);
        
        // Read remaining
        read_data(data);
        if (data !== 4) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Last data mismatch in read_count_normal: expected 4, got %0d", data);
        end
        
        check_status(0, 1);
    endtask
    
    // Test: read_count_wrapped
    task test_read_count_wrapped();
        logic [W-1:0] data;
        $display("Testing read_count_wrapped...");
        reset_dut();
        
        // Fill FIFO
        for (int i = 0; i < DP; i++) begin
            write_data(i * 3);
        end
        
        // Read all but one
        for (int i = 0; i < DP-1; i++) begin
            read_data(data);
            if (data !== (i * 3)) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch in read_count_wrapped: expected %0d, got %0d", i*3, data);
            end
        end
        
        // Write more to cause wraparound
        write_data(100);
        
        // Read remaining old data
        read_data(data);
        if (data !== ((DP-1) * 3)) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Old data mismatch: expected %0d, got %0d", (DP-1)*3, data);
        end
        
        // Read new data
        read_data(data);
        if (data !== 100) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] New data mismatch: expected 100, got %0d", data);
        end
        
        check_status(0, 1);
    endtask
    
    // Main test flow
    initial begin
        // Wait for clocks
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Run all tests
        test_write_count_normal();
        test_write_count_wrapped();
        test_read_count_normal();
        test_read_count_wrapped();
        
        // All tests passed
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Test timeout");
    end
    
endmodule
