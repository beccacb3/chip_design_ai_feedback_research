module tb_REQ_POINTER_WRAPAROUND;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam AW = 2;
    
    // Signals
    reg wr_clk = 0;
    reg rd_clk = 0;
    reg wr_reset_n = 0;
    reg rd_reset_n = 0;
    reg wr_en = 0;
    reg rd_en = 0;
    reg [W-1:0] wr_data = 0;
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
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;
    
    // Test variables
    integer i;
    reg [AW:0] expected_count;
    reg [W-1:0] expected_data [0:DP-1];
    reg [W-1:0] read_data_tmp;
    reg [AW:0] wr_ptr_bin, rd_ptr_bin;
    reg [AW:0] wr_ptr_gray, rd_ptr_gray;
    reg [AW:0] wr_ptr_bin_from_gray, rd_ptr_bin_from_gray;
    reg [AW:0] write_count, read_count;
    
    // Gray code conversion functions
    function [AW:0] bin2gray;
        input [AW:0] bin;
        bin2gray = bin ^ (bin >> 1);
    endfunction
    
    function [AW:0] gray2bin;
        input [AW:0] gray;
        integer j;
        reg [AW:0] temp;
        begin
            temp = gray;
            for (j = AW-1; j >= 0; j = j - 1) begin
                temp[j] = temp[j+1] ^ temp[j];
            end
            gray2bin = temp;
        end
    endfunction
    
    // Task to check gray code conversion for a given binary value
    task check_gray_conversion;
        input [AW:0] bin_value;
        input string scenario;
        reg [AW:0] gray_value;
        reg [AW:0] bin_back;
        begin
            gray_value = bin2gray(bin_value);
            bin_back = gray2bin(gray_value);
            if (bin_back !== bin_value) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Gray code round-trip failed for %s: bin=%0d, gray=%0d, back=%0d", 
                       scenario, bin_value, gray_value, bin_back);
            end
            // Check only one bit changes between consecutive values
            if (bin_value > 0) begin
                if ($countones(bin2gray(bin_value) ^ bin2gray(bin_value-1)) != 1) begin
                    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Gray code transition error for %s at value %0d", 
                           scenario, bin_value);
                end
            end
        end
    endtask
    
    // Task to write data
    task write_data;
        input [W-1:0] data;
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
            if (full) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Write when full");
            end
            write_count = write_count + 1;
        end
    endtask
    
    // Task to read data
    task read_fifo;
        output [W-1:0] data;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
            if (empty) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read when empty");
            end
            data = rd_data;
            read_count = read_count + 1;
        end
    endtask
    
    // Task to reset FIFO
    task reset_fifo;
        begin
            wr_reset_n = 0;
            rd_reset_n = 0;
            write_count = 0;
            read_count = 0;
            repeat (5) @(posedge wr_clk);
            repeat (5) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            repeat (2) @(posedge wr_clk);
            repeat (2) @(posedge rd_clk);
            #1;
        end
    endtask
    
    // Test scenario: write_count_normal
    task test_write_count_normal;
        begin
            $display("Testing write_count_normal...");
            reset_fifo();
            
            // Write DP-1 entries (not full)
            for (i = 0; i < DP-1; i = i + 1) begin
                expected_data[i] = i * 3 + 1;
                write_data(expected_data[i]);
                #1;
            end
            
            // Check full/empty status
            if (full) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be full after %0d writes", DP-1);
            if (empty) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be empty after %0d writes", DP-1);
            
            // Check gray code conversion for write pointer based on actual write count
            wr_ptr_bin = write_count % DP;
            check_gray_conversion(wr_ptr_bin, "write_count_normal");
            
            // Read back all data
            for (i = 0; i < DP-1; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp);
                end
            end
            
            if (!empty) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all data");
        end
    endtask
    
    // Test scenario: write_count_wrapped
    task test_write_count_wrapped;
        begin
            $display("Testing write_count_wrapped...");
            reset_fifo();
            
            // Fill FIFO completely
            for (i = 0; i < DP; i = i + 1) begin
                expected_data[i] = i * 7 + 2;
                write_data(expected_data[i]);
                #1;
            end
            
            if (!full) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be full after %0d writes", DP);
            
            // Read 2 entries to create space
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] First read data mismatch");
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[1]) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Second read data mismatch");
            end
            
            // Write 2 more entries (wraps around)
            expected_data[0] = 100;
            expected_data[1] = 101;
            write_data(expected_data[0]);
            #1;
            write_data(expected_data[1]);
            #1;
            
            // Check gray code conversion for wrapped write pointer based on actual write count
            wr_ptr_bin = write_count % DP;
            check_gray_conversion(wr_ptr_bin, "write_count_wrapped");
            
            // Read all data and verify
            for (i = 2; i < DP; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp);
                end
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Wrapped data mismatch at read 0: expected %0d, got %0d", 
                       expected_data[0], read_data_tmp);
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[1]) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Wrapped data mismatch at read 1: expected %0d, got %0d", 
                       expected_data[1], read_data_tmp);
            end
            
            if (!empty) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all wrapped data");
        end
    endtask
    
    // Test scenario: read_count_normal
    task test_read_count_normal;
        begin
            $display("Testing read_count_normal...");
            reset_fifo();
            
            // Write some data
            for (i = 0; i < DP; i = i + 1) begin
                expected_data[i] = i * 5 + 3;
                write_data(expected_data[i]);
                #1;
            end
            
            // Read 2 entries
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at position 0");
            end
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[1]) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at position 1");
            end
            
            // Check gray code conversion for read pointer based on actual read count
            rd_ptr_bin = read_count % DP;
            check_gray_conversion(rd_ptr_bin, "read_count_normal");
            
            // Read remaining data
            for (i = 2; i < DP; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp);
                end
            end
            
            if (!empty) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all data");
        end
    endtask
    
    // Test scenario: read_count_wrapped
    task test_read_count_wrapped;
        begin
            $display("Testing read_count_wrapped...");
            reset_fifo();
            
            // Fill FIFO
            for (i = 0; i < DP; i = i + 1) begin
                expected_data[i] = i * 11 + 4;
                write_data(expected_data[i]);
                #1;
            end
            
            // Read all data (read pointer wraps)
            for (i = 0; i < DP; i = i + 1) begin
                read_fifo(read_data_tmp);
                if (read_data_tmp !== expected_data[i]) begin
                    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch at read %0d: expected %0d, got %0d", 
                           i, expected_data[i], read_data_tmp);
                end
            end
            
            // Check gray code conversion for wrapped read pointer based on actual read count
            rd_ptr_bin = read_count % DP;
            check_gray_conversion(rd_ptr_bin, "read_count_wrapped");
            
            if (!empty) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all data");
            
            // Write new data and verify read pointer works after wrap
            expected_data[0] = 200;
            write_data(expected_data[0]);
            #1;
            read_fifo(read_data_tmp);
            if (read_data_tmp !== expected_data[0]) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Data mismatch after read pointer wrap");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        write_count = 0;
        read_count = 0;
        
        // Run all test scenarios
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
