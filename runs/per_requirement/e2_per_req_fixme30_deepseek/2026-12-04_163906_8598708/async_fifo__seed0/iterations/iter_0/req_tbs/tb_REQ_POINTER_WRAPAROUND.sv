`timescale 1ns/1ps

module tb_REQ_POINTER_WRAPAROUND;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam AW = 2;
    
    // DUT signals
    reg wr_clk, wr_reset_n, wr_en;
    reg [W-1:0] wr_data;
    wire full, afull;
    reg rd_clk, rd_reset_n, rd_en;
    wire empty, aempty;
    wire [W-1:0] rd_data;
    
    // Testbench control
    integer errors = 0;
    
    // Clock generation
    initial begin
        wr_clk = 0;
        rd_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end
    
    initial begin
        forever #7 rd_clk = ~rd_clk;
    end
    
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
    
    // Helper task: Write data
    task write_data(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask
    
    // Helper task: Read data
    task read_data(output [W-1:0] data);
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(negedge rd_clk);
            rd_en = 0;
            data = rd_data;
        end
    endtask
    
    // Helper task: Wait for full
    task wait_for_full;
        begin
            wait(full == 1);
        end
    endtask
    
    // Helper task: Wait for empty
    task wait_for_empty;
        begin
            wait(empty == 1);
        end
    endtask
    
    // Test scenario: write_count_normal
    task test_write_count_normal;
        reg [W-1:0] expected_data;
        integer i;
        begin
            $display("Testing write_count_normal...");
            
            // Reset
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            @(negedge wr_clk);
            @(negedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            @(negedge wr_clk);
            @(negedge rd_clk);
            
            // Write 3 entries (not full)
            for (i = 0; i < 3; i = i + 1) begin
                write_data(i);
            end
            
            // Check full is not asserted
            if (full !== 0) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be full after 3 writes");
            end
            
            // Read back and verify
            for (i = 0; i < 3; i = i + 1) begin
                read_data(expected_data);
                if (expected_data !== i) begin
                    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at normal write count, expected %0d got %0d", i, expected_data);
                end
            end
            
            // Check empty
            if (empty !== 1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all data");
            end
        end
    endtask
    
    // Test scenario: write_count_wrapped
    task test_write_count_wrapped;
        reg [W-1:0] expected_data;
        integer i;
        begin
            $display("Testing write_count_wrapped...");
            
            // Reset
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            @(negedge wr_clk);
            @(negedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            @(negedge wr_clk);
            @(negedge rd_clk);
            
            // Fill FIFO completely (4 entries)
            for (i = 0; i < 4; i = i + 1) begin
                write_data(i);
            end
            
            // Check full
            if (full !== 1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be full after 4 writes");
            end
            
            // Read 2 entries
            for (i = 0; i < 2; i = i + 1) begin
                read_data(expected_data);
                if (expected_data !== i) begin
                    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch during wrapped write test, expected %0d got %0d", i, expected_data);
                end
            end
            
            // Write 2 more entries (wraps around)
            for (i = 4; i < 6; i = i + 1) begin
                write_data(i);
            end
            
            // Read remaining 4 entries
            for (i = 2; i < 6; i = i + 1) begin
                read_data(expected_data);
                if (expected_data !== i) begin
                    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch after wraparound, expected %0d got %0d", i, expected_data);
                end
            end
            
            // Check empty
            if (empty !== 1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all wrapped data");
            end
        end
    endtask
    
    // Test scenario: read_count_normal
    task test_read_count_normal;
        reg [W-1:0] expected_data;
        integer i;
        begin
            $display("Testing read_count_normal...");
            
            // Reset
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            @(negedge wr_clk);
            @(negedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            @(negedge wr_clk);
            @(negedge rd_clk);
            
            // Write 2 entries
            for (i = 0; i < 2; i = i + 1) begin
                write_data(i);
            end
            
            // Read 1 entry
            read_data(expected_data);
            if (expected_data !== 0) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] First read data mismatch, expected 0 got %0d", expected_data);
            end
            
            // Write 1 more
            write_data(2);
            
            // Read remaining 2
            for (i = 1; i < 3; i = i + 1) begin
                read_data(expected_data);
                if (expected_data !== i) begin
                    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read count normal data mismatch, expected %0d got %0d", i, expected_data);
                end
            end
            
            // Check empty
            if (empty !== 1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after read_count_normal test");
            end
        end
    endtask
    
    // Test scenario: read_count_wrapped
    task test_read_count_wrapped;
        reg [W-1:0] expected_data;
        integer i;
        begin
            $display("Testing read_count_wrapped...");
            
            // Reset
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            @(negedge wr_clk);
            @(negedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            @(negedge wr_clk);
            @(negedge rd_clk);
            
            // Fill FIFO completely
            for (i = 0; i < 4; i = i + 1) begin
                write_data(i);
            end
            
            // Read all 4 (read pointer wraps)
            for (i = 0; i < 4; i = i + 1) begin
                read_data(expected_data);
                if (expected_data !== i) begin
                    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read wrapped data mismatch, expected %0d got %0d", i, expected_data);
                end
            end
            
            // Check empty
            if (empty !== 1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after read_count_wrapped test");
            end
            
            // Write again to verify pointers work after wrap
            write_data(10);
            read_data(expected_data);
            if (expected_data !== 10) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Post-wrap write/read mismatch, expected 10 got %0d", expected_data);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Run all test scenarios
        test_write_count_normal;
        test_write_count_wrapped;
        test_read_count_normal;
        test_read_count_wrapped;
        
        // All tests passed
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Testbench timeout");
    end

endmodule
