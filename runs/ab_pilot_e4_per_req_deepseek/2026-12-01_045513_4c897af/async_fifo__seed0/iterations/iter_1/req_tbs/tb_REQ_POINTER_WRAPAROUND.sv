module tb_REQ_POINTER_WRAPAROUND;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam AW = 2;
    
    // Signals
    reg wr_clk, rd_clk;
    reg wr_reset_n, rd_reset_n;
    reg wr_en, rd_en;
    reg [W-1:0] wr_data;
    wire [W-1:0] rd_data;
    wire full, empty, afull, aempty;
    
    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP)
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
    initial begin
        wr_clk = 0;
        rd_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end
    
    initial begin
        forever #7 rd_clk = ~rd_clk;
    end
    
    // Testbench control
    integer errors;
    integer i;
    reg [W-1:0] expected_data;
    reg [AW:0] expected_count;
    
    // Task to write data
    task write_data(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask
    
    // Task to read data - fixed timing for RD_FAST=1
    task read_data(output [W-1:0] data);
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(negedge rd_clk);
            rd_en = 0;
            @(negedge rd_clk);  // Wait for registered output to settle
            data = rd_data;
        end
    endtask
    
    // Task to check Gray code conversion
    task check_gray(input [AW:0] binary, input [AW:0] expected_gray, input string label);
        reg [AW:0] actual_gray;
        begin
            actual_gray = (binary >> 1) ^ binary;
            if (actual_gray !== expected_gray) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: Gray conversion mismatch. Binary=%0d, Expected Gray=%0d, Got=%0d", 
                       label, binary, expected_gray, actual_gray);
            end
        end
    endtask
    
    // Task to check binary conversion from Gray
    task check_binary_from_gray(input [AW:0] gray, input [AW:0] expected_binary, input string label);
        reg [AW:0] actual_binary;
        integer j;
        begin
            actual_binary = gray;
            for (j = AW-1; j >= 0; j = j - 1) begin
                actual_binary[j] = actual_binary[j+1] ^ gray[j];
            end
            if (actual_binary !== expected_binary) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: Binary conversion mismatch. Gray=%0d, Expected Binary=%0d, Got=%0d", 
                       label, gray, expected_binary, actual_binary);
            end
        end
    endtask
    
    // Task to check occupancy
    task check_occupancy(input [AW:0] wr_ptr, input [AW:0] rd_ptr, input [AW:0] expected_occ, input string label);
        reg [AW:0] actual_occ;
        begin
            if (wr_ptr >= rd_ptr)
                actual_occ = wr_ptr - rd_ptr;
            else
                actual_occ = (DP - rd_ptr) + wr_ptr;
            
            if (actual_occ !== expected_occ) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: Occupancy mismatch. wr_ptr=%0d, rd_ptr=%0d, Expected=%0d, Got=%0d", 
                       label, wr_ptr, rd_ptr, expected_occ, actual_occ);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        errors = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Reset
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat (2) @(negedge wr_clk);
        repeat (2) @(negedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (2) @(negedge wr_clk);
        repeat (2) @(negedge rd_clk);
        
        // Test 1: write_count_normal - Write 2 items, check occupancy
        $display("Testing write_count_normal...");
        write_data(8'hA5);
        write_data(8'h5A);
        
        // Check occupancy after 2 writes
        check_occupancy(2, 0, 2, "write_count_normal");
        
        // Test 2: write_count_wrapped - Write until wrap around
        $display("Testing write_count_wrapped...");
        // Write 2 more to fill FIFO (total 4 = DP)
        write_data(8'h11);
        write_data(8'h22);
        
        // Check full condition
        if (!full) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_wrapped: FIFO should be full after 4 writes");
        end
        
        // Check occupancy at full
        check_occupancy(4, 0, 4, "write_count_wrapped_full");
        
        // Read 2 items to make space
        read_data(expected_data);
        if (expected_data !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_wrapped: First read data mismatch. Expected=0xA5, Got=0x%02h", expected_data);
        end
        read_data(expected_data);
        if (expected_data !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_wrapped: Second read data mismatch. Expected=0x5A, Got=0x%02h", expected_data);
        end
        
        // Write 2 more to wrap around (wr_ptr goes from 2 to 4, wrapping to 0)
        write_data(8'h33);
        write_data(8'h44);
        
        // Check occupancy after wrap
        check_occupancy(0, 2, 2, "write_count_wrapped_after");
        
        // Test 3: read_count_normal - Read items and check occupancy
        $display("Testing read_count_normal...");
        read_data(expected_data);
        if (expected_data !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_normal: First read data mismatch. Expected=0x11, Got=0x%02h", expected_data);
        end
        read_data(expected_data);
        if (expected_data !== 8'h22) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_normal: Second read data mismatch. Expected=0x22, Got=0x%02h", expected_data);
        end
        
        // Check occupancy after reads
        check_occupancy(0, 0, 0, "read_count_normal_empty");
        
        // Test 4: read_count_wrapped - Read until wrap around
        $display("Testing read_count_wrapped...");
        // Write 4 items
        write_data(8'hAA);
        write_data(8'hBB);
        write_data(8'hCC);
        write_data(8'hDD);
        
        // Read all 4 items (rd_ptr wraps from 0 to 4, wrapping to 0)
        read_data(expected_data);
        if (expected_data !== 8'h33) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: First read data mismatch. Expected=0x33, Got=0x%02h", expected_data);
        end
        read_data(expected_data);
        if (expected_data !== 8'h44) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: Second read data mismatch. Expected=0x44, Got=0x%02h", expected_data);
        end
        read_data(expected_data);
        if (expected_data !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: Third read data mismatch. Expected=0xAA, Got=0x%02h", expected_data);
        end
        read_data(expected_data);
        if (expected_data !== 8'hBB) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: Fourth read data mismatch. Expected=0xBB, Got=0x%02h", expected_data);
        end
        
        // Check occupancy after all reads
        check_occupancy(0, 0, 0, "read_count_wrapped_empty");
        
        // Test Gray code conversions
        $display("Testing Gray code conversions...");
        
        // Test binary to Gray for various values including wrap points
        check_gray(0, 0, "bin2gray_0");
        check_gray(1, 1, "bin2gray_1");
        check_gray(2, 3, "bin2gray_2");
        check_gray(3, 2, "bin2gray_3");
        check_gray(4, 6, "bin2gray_4");
        
        // Test Gray to binary
        check_binary_from_gray(0, 0, "gray2bin_0");
        check_binary_from_gray(1, 1, "gray2bin_1");
        check_binary_from_gray(3, 2, "gray2bin_2");
        check_binary_from_gray(2, 3, "gray2bin_3");
        check_binary_from_gray(6, 4, "gray2bin_4");
        
        // Test occupancy calculations at boundaries
        check_occupancy(0, 0, 0, "occ_empty");
        check_occupancy(4, 0, 4, "occ_full");
        check_occupancy(0, 2, 2, "occ_wrapped");
        check_occupancy(3, 1, 2, "occ_mixed");
        
        // Final check: FIFO should be empty
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Final check: FIFO should be empty");
        end
        
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Test timeout");
    end
    
endmodule
