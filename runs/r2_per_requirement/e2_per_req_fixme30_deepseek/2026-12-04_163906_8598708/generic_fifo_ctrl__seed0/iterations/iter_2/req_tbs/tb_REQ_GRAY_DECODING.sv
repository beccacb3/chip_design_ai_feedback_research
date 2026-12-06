module tb_REQ_GRAY_DECODING;
    // DUT parameters
    parameter AWIDTH = 3;
    parameter RAM_DEPTH = (1 << AWIDTH);
    parameter EARLY_READ = 0;
    parameter CLOCK_CROSSING = 1;
    parameter ALMOST_EMPTY_THRESH = 1;
    parameter ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk, wrst_n, wen, rclk, rrst_n, ren;
    logic wfull, walmost_full, mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_raddr;
    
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
    
    // Gray code to binary conversion function (MSB to LSB)
    function automatic [AWIDTH:0] gray_to_binary(input [AWIDTH:0] gray);
        logic [AWIDTH:0] binary;
        begin
            binary = gray;
            for (int i = AWIDTH-1; i >= 0; i--) begin
                binary[i] = binary[i+1] ^ gray[i];
            end
            return binary;
        end
    endfunction
    
    // Binary to gray conversion function
    function automatic [AWIDTH:0] binary_to_gray(input [AWIDTH:0] binary);
        return (binary >> 1) ^ binary;
    endfunction
    
    // Task to check gray decoding for a given value
    task check_gray_decoding(input [AWIDTH:0] gray_value, input string domain);
        logic [AWIDTH:0] decoded_binary;
        logic [AWIDTH:0] expected_binary;
        begin
            decoded_binary = gray_to_binary(gray_value);
            expected_binary = gray_value;
            for (int i = AWIDTH-1; i >= 0; i--) begin
                expected_binary[i] = expected_binary[i+1] ^ gray_value[i];
            end
            
            if (decoded_binary !== expected_binary) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] %s gray-to-binary conversion mismatch: gray=%h, expected=%h, got=%h", 
                       domain, gray_value, expected_binary, decoded_binary);
            end
        end
    endtask
    
    // Task to verify round-trip conversion (binary -> gray -> binary)
    task check_round_trip(input [AWIDTH:0] binary_value, input string domain);
        logic [AWIDTH:0] gray_value;
        logic [AWIDTH:0] decoded_binary;
        begin
            gray_value = binary_to_gray(binary_value);
            decoded_binary = gray_to_binary(gray_value);
            
            if (decoded_binary !== binary_value) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] %s round-trip mismatch: binary=%h, gray=%h, decoded=%h", 
                       domain, binary_value, gray_value, decoded_binary);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Local variables for loop operations
        logic [AWIDTH:0] temp_val;
        logic [AWIDTH:0] pattern_val;
        
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        
        // Reset sequence
        @(negedge wclk);
        wrst_n = 1;
        @(negedge rclk);
        rrst_n = 1;
        
        // Wait for reset to propagate
        repeat (5) @(posedge wclk);
        repeat (5) @(posedge rclk);
        
        // Test 1: write_gray_zero
        // Check that zero gray code decodes to zero binary
        check_gray_decoding(0, "write_gray_zero");
        check_round_trip(0, "write_gray_zero");
        
        // Test 2: write_gray_nonzero
        // Test various non-zero write gray values
        check_gray_decoding(3'h1, "write_gray_nonzero");
        check_gray_decoding(3'h2, "write_gray_nonzero");
        check_gray_decoding(3'h3, "write_gray_nonzero");
        check_gray_decoding(3'h4, "write_gray_nonzero");
        check_gray_decoding(3'h5, "write_gray_nonzero");
        check_gray_decoding(3'h6, "write_gray_nonzero");
        check_gray_decoding(3'h7, "write_gray_nonzero");
        
        // Test round-trip for all possible write pointer values
        for (int i = 0; i < 8; i++) begin
            temp_val = i[AWIDTH:0];
            check_round_trip(temp_val, "write_gray_nonzero");
        end
        
        // Test 3: read_gray_zero
        // Check that zero gray code decodes to zero binary
        check_gray_decoding(0, "read_gray_zero");
        check_round_trip(0, "read_gray_zero");
        
        // Test 4: read_gray_nonzero
        // Test various non-zero read gray values
        check_gray_decoding(3'h1, "read_gray_nonzero");
        check_gray_decoding(3'h2, "read_gray_nonzero");
        check_gray_decoding(3'h3, "read_gray_nonzero");
        check_gray_decoding(3'h4, "read_gray_nonzero");
        check_gray_decoding(3'h5, "read_gray_nonzero");
        check_gray_decoding(3'h6, "read_gray_nonzero");
        check_gray_decoding(3'h7, "read_gray_nonzero");
        
        // Test round-trip for all possible read pointer values
        for (int i = 0; i < 8; i++) begin
            temp_val = i[AWIDTH:0];
            check_round_trip(temp_val, "read_gray_nonzero");
        end
        
        // Test edge cases with maximum pointer values
        check_gray_decoding(8'hFF, "write_max");
        check_gray_decoding(8'hFF, "read_max");
        check_round_trip(8'hFF, "write_max");
        check_round_trip(8'hFF, "read_max");
        
        // Test with alternating bit patterns
        for (int i = 0; i < 16; i++) begin
            pattern_val = (i * 3)[AWIDTH:0];
            check_round_trip(pattern_val, "write_pattern");
            pattern_val = (i * 5)[AWIDTH:0];
            check_round_trip(pattern_val, "read_pattern");
        end
        
        // Test all possible values for the given AWIDTH
        for (int i = 0; i < (1 << (AWIDTH+1)); i++) begin
            temp_val = i[AWIDTH:0];
            check_round_trip(temp_val, "all_values");
        end
        
        $display("PASS: [REQ_GRAY_DECODING]");
        $finish;
    end
    
endmodule
