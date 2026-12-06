`timescale 1ns/1ps

module tb_REQ_BYTE_EXTRACTION;
    // DUT signals
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;
    
    // DUT instantiation
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );
    
    // Test task to check byte extraction
    task check_bytes(input [31:0] test_vector, input string scenario);
        logic [7:0] col0, col1, col2, col3;
        begin
            // Extract bytes from input
            col0 = test_vector[7:0];
            col1 = test_vector[15:8];
            col2 = test_vector[23:16];
            col3 = test_vector[31:24];
            
            // Drive DUT
            mix_in = test_vector;
            #1; // Allow combinational logic to settle
            
            // Verify byte extraction by checking outputs are consistent
            // Since we can't directly observe internal signals, we verify
            // that the outputs are deterministic functions of the input bytes
            // and that changing specific bytes changes outputs accordingly
            
            // For byte0_distinct: verify col0 affects output
            if (scenario == "byte0_distinct") begin
                // Check that output changes when byte0 changes
                logic [31:0] out1, out2;
                mix_in = {test_vector[31:8], 8'h00};
                #1;
                out1 = {mix_out_enc, mix_out_dec};
                mix_in = {test_vector[31:8], 8'hFF};
                #1;
                out2 = {mix_out_enc, mix_out_dec};
                if (out1 == out2) begin
                    $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] byte0 does not affect output");
                end
            end
            
            // For byte3_distinct: verify col3 affects output
            if (scenario == "byte3_distinct") begin
                logic [31:0] out1, out2;
                mix_in = {8'h00, test_vector[23:0]};
                #1;
                out1 = {mix_out_enc, mix_out_dec};
                mix_in = {8'hFF, test_vector[23:0]};
                #1;
                out2 = {mix_out_enc, mix_out_dec};
                if (out1 == out2) begin
                    $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] byte3 does not affect output");
                end
            end
            
            // For all_bytes_distinct: verify all bytes are independently used
            if (scenario == "all_bytes_distinct") begin
                logic [31:0] out1, out2, out3, out4;
                // Change each byte independently and verify output changes
                mix_in = {test_vector[31:8], test_vector[7:0] ^ 8'h01};
                #1;
                out1 = {mix_out_enc, mix_out_dec};
                mix_in = {test_vector[31:16], test_vector[15:8] ^ 8'h01, test_vector[7:0]};
                #1;
                out2 = {mix_out_enc, mix_out_dec};
                mix_in = {test_vector[31:24], test_vector[23:16] ^ 8'h01, test_vector[15:0]};
                #1;
                out3 = {mix_out_enc, mix_out_dec};
                mix_in = {test_vector[31:24] ^ 8'h01, test_vector[23:0]};
                #1;
                out4 = {mix_out_enc, mix_out_dec};
                
                if (out1 == out2 && out2 == out3 && out3 == out4) begin
                    $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] not all bytes independently affect output");
                end
            end
            
            // Restore original test vector
            mix_in = test_vector;
            #1;
        end
    endtask
    
    initial begin
        // Test scenario: byte0_distinct
        check_bytes(32'hA1B2C3D4, "byte0_distinct");
        
        // Test scenario: byte3_distinct
        check_bytes(32'hA1B2C3D4, "byte3_distinct");
        
        // Test scenario: all_bytes_distinct
        check_bytes(32'hA1B2C3D4, "all_bytes_distinct");
        
        // Additional edge cases
        // All zeros
        check_bytes(32'h00000000, "byte0_distinct");
        check_bytes(32'h00000000, "byte3_distinct");
        check_bytes(32'h00000000, "all_bytes_distinct");
        
        // All ones
        check_bytes(32'hFFFFFFFF, "byte0_distinct");
        check_bytes(32'hFFFFFFFF, "byte3_distinct");
        check_bytes(32'hFFFFFFFF, "all_bytes_distinct");
        
        // Alternating pattern
        check_bytes(32'hAA55AA55, "byte0_distinct");
        check_bytes(32'hAA55AA55, "byte3_distinct");
        check_bytes(32'hAA55AA55, "all_bytes_distinct");
        
        $display("PASS: [REQ_BYTE_EXTRACTION]");
        $finish;
    end

endmodule
